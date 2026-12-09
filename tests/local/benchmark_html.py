#!/usr/bin/env python3
"""Compare les deux méthodes d'extraction sur un même HTML local."""
import statistics
import sys
import threading
import time
from pathlib import Path
from bs4 import BeautifulSoup

html = Path(sys.argv[1]).read_text(encoding='utf-8')
for mode in ('thread', 'direct'):
    durees = []
    for _ in range(5):
        debut = time.perf_counter()
        for _ in range(8):
            soup = BeautifulSoup(html, 'html5lib')
            def extraire():
                return [element.text.strip() for element in soup.find_all('span', class_='break-all cursor-pointer text-major2')]
            if mode == 'thread':
                thread = threading.Thread(target=extraire)
                thread.start()
                thread.join()
            else:
                extraire()
        durees.append(time.perf_counter() - debut)
    print('{} : min={:.3f} médiane={:.3f} moyenne={:.3f} max={:.3f} s'.format(
        mode, min(durees), statistics.median(durees), statistics.mean(durees), max(durees)))
