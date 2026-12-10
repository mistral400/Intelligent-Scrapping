# Auteur : Matisse Rhéa
"""ECHO v0.1.0 : présentation CLI sans dépendance externe."""
import itertools
import sys
import threading
import time

_COLORS = {'info': (138, 180, 232), 'success': (141, 198, 155),
           'warning': (228, 189, 114), 'error': (229, 128, 128),
           'detail': (136, 136, 136), 'animation': (181, 162, 237),
           'text': (229, 229, 229)}
_SYMBOLS = {'info': '●', 'success': '✓', 'warning': '!', 'error': '✗', 'detail': '·'}
_LOCK = threading.RLock()


def _tty(stream):
    return bool(getattr(stream, 'isatty', lambda: False)()) and __import__('os').environ.get('TERM') != 'dumb'


def _color(text, kind, stream):
    if not _tty(stream):
        return text
    r, g, b = _COLORS[kind]
    return '\033[38;2;{};{};{}m{}\033[0m'.format(r, g, b, text)


def message(kind, text, level=0, last=False, stream=None):
    stream = stream or sys.stdout
    branch = ('  ' * (max(0, level) - 1) + ('└─ ' if last else '├─ ')) if level else ''
    with _LOCK:
        stream.write(branch + _color(_SYMBOLS[kind], kind, stream) + ' ' +
                     _color(str(text), 'detail' if kind == 'detail' else 'text', stream) + '\n')
        stream.flush()


def info(text, **kwargs): message('info', text, **kwargs)
def success(text, **kwargs): message('success', text, **kwargs)
def warning(text, **kwargs): message('warning', text, **kwargs)
def error(text, **kwargs): message('error', text, **kwargs)
def detail(text, **kwargs): message('detail', text, **kwargs)


def stream(text, delay=0.02, output=None):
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
    """Utiliser start(), puis finish() avec le résultat réel de l'opération."""
    def __init__(self, text, output=None):
        self.text = text
        self.output = output or sys.stdout
        self.started = None
        self._stop = threading.Event()
        self._thread = None

    def start(self):
        self.started = time.monotonic()
        if _tty(self.output):
            self._thread = threading.Thread(target=self._animate, daemon=True)
            self._thread.start()
        return self

    def _animate(self):
        for frame in itertools.cycle('⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'):
            if self._stop.is_set():
                break
            with _LOCK:
                self.output.write('\r\033[2K' + _color(frame, 'animation', self.output) + ' ' + self.text)
                self.output.flush()
            self._stop.wait(0.08)

    def finish(self, ok=True, text=None):
        if self.started is None:
            raise RuntimeError('Spinner non démarré')
        self._stop.set()
        if self._thread:
            self._thread.join()
            with _LOCK:
                self.output.write('\r\033[2K')
        duration = time.monotonic() - self.started
        message('success' if ok else 'error', '{} ({:.2f} s)'.format(text or self.text, duration), stream=self.output)
