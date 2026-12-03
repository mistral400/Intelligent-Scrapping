#! usr/bin/env/ python3


import threading
import time

def travail(nom, delai):
    while True:
        time.sleep(delai)

t1 = threading.Thread(target=travail, args=("Thread-1", 1.0), name="Thread-1")
t2 = threading.Thread(target=travail, args=("Thread-2", 2.0), name="Thread-2")
t1.start()
t2.start()

while True:
    time.sleep(1.0)
EOF
