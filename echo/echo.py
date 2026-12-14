# Auteur : Matisse Rhéaume-Viale
"""ECHO v0.1.0 : bibliothèque de présentation CLI sans dépendance externe."""
import itertools
import os
import sys
import threading
import time

# Palette de couleurs RGB (24 bits) associée à chaque type de message.
_COLORS = {
    'info': (138, 180, 232),
    'success': (141, 198, 155),
    'warning': (228, 189, 114),
    'error': (229, 128, 128),
    'detail': (136, 136, 136),
    'text': (229, 229, 229),
}

# Palette dédiée au spinner (bleu et rouge).
_SPINNER_COLORS = [(80, 150, 255), (235, 85, 85)]

# Symboles affichés devant chaque catégorie de message.
_SYMBOLS = {'info': '●', 'success': '✓', 'warning': '!', 'error': '✗', 'detail': '·'}

# Verrou réentrant pour éviter que plusieurs threads n'entremêlent leurs écritures terminal.
_LOCK = threading.RLock()


def _tty(stream):
    """Retourne True si le flux de sortie est un terminal interactif (hors TERM=dumb)."""
    return bool(getattr(stream, 'isatty', lambda: False)()) and os.environ.get('TERM') != 'dumb'


def _use_color(stream):
    """Retourne True si les couleurs ANSI doivent être émises sur `stream`."""
    color_env = os.environ.get('ECHO_COLOR', 'auto')
    if color_env == '1':
        return True
    if color_env == '0':
        return False
    return _tty(stream)


def _rgb(text, rgb, stream):
    """Enrobe `text` d'une séquence ANSI truecolor à partir d'un tuple (R, G, B)."""
    if not _use_color(stream):
        return text
    r, g, b = rgb
    return '\033[38;2;{};{};{}m{}\033[0m'.format(r, g, b, text)


def _color(text, kind, stream):
    """Enrobe `text` avec la couleur associée à la catégorie `kind`."""
    return _rgb(text, _COLORS[kind], stream)


def message(kind, text, level=0, last=False, stream=None):
    """Affiche un message typé, coloré et éventuellement indenté en arborescence."""
    stream = stream or sys.stdout
    branch = ('  ' * (max(0, level) - 1) + ('└─ ' if last else '├─ ')) if level else ''
    with _LOCK:
        stream.write(
            branch
            + _color(_SYMBOLS[kind], kind, stream)
            + ' '
            + _color(str(text), 'detail' if kind == 'detail' else 'text', stream)
            + '\n'
        )
        stream.flush()


# Raccourcis publics pour chaque type de message.
def info(text, **kwargs): message('info', text, **kwargs)
def success(text, **kwargs): message('success', text, **kwargs)
def warning(text, **kwargs): message('warning', text, **kwargs)
def error(text, **kwargs): message('error', text, **kwargs)
def detail(text, **kwargs): message('detail', text, **kwargs)


def stream(text, delay=0.02, output=None):
    """Affiche `text` caractère par caractère avec un délai (ou d'un bloc hors TTY)."""
    output = output or sys.stdout
    with _LOCK:
        if not _tty(output) or delay <= 0:
            output.write(str(text) + '\n')
        else:
            for char in str(text):
                output.write(char)
                output.flush()
                time.sleep(delay)
            output.write('\n')
        output.flush()


class Spinner:
    """Indicateur de progression animé sur un thread dédié (bleu et rouge)."""
    def __init__(self, text, output=None, colors=None):
        self.text = text
        self.output = output or sys.stdout
        self.colors = colors or _SPINNER_COLORS
        self.started = None
        self._stop = threading.Event()
        self._thread = None

    def start(self):
        """Démarre le chronomètre et lance l'animation si la sortie est un TTY."""
        self.started = time.monotonic()
        if _tty(self.output):
            self._thread = threading.Thread(target=self._animate, daemon=True)
            self._thread.start()
        return self

    def _animate(self):
        """Boucle d'animation du spinner tant que `_stop` n'est pas déclenché."""
        frames = itertools.cycle('⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏')
        palette = itertools.cycle(self.colors)
        for frame, rgb in zip(frames, palette):
            if self._stop.is_set():
                break
            with _LOCK:
                self.output.write('\r\033[2K' + _rgb(frame, rgb, self.output) + ' ' + self.text)
                self.output.flush()
            self._stop.wait(0.08)

    def finish(self, ok=True, text=None):
        """Arrête le spinner et affiche un message de succès ou d'erreur avec la durée."""
        if self.started is None:
            raise RuntimeError('Spinner non démarré')
        self._stop.set()
        if self._thread:
            self._thread.join()
            with _LOCK:
                self.output.write('\r\033[2K')
        duration = time.monotonic() - self.started
        message('success' if ok else 'error', '{} ({:.2f} s)'.format(text or self.text, duration), stream=self.output)
