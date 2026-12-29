"""Szuka i pobiera pojedyncze nagrania CC0 ze zbioru FSD50K, bez ściągania całych 24 GB.

    python3 -I tools/sounds/find_sounds.py spis KATALOG
    python3 -I tools/sounds/find_sounds.py szukaj KATALOG 'splash|water' --od 0.5 --do 10
    python3 -I tools/sounds/find_sounds.py pobierz KATALOG 250317 391969

„spis” wystarczy zrobić raz: pobiera opisy (ok. 15 MB) i zapisuje opisy.json. „pobierz” zapisuje
nagrania w KATALOG/nagrania. Oba są potrzebne skryptowi prepare_sounds.py. KATALOG załóż poza
repozytorium. Zenodo prosi o 10 sekund przerwy między pobraniami, więc skrypt czeka. Potrzebuje curl.
"""

import argparse
import csv
import io
import json
import pathlib
import re
import struct
import subprocess
import time
import zipfile
import zlib

BASE = "https://zenodo.org/api/records/4060432/files/"
AGENT = "game-asset-fetch/1.0"
PAUSE = 10
PART = 3221225472  # wielkość jednej części archiwum
LAST = {"dev": 5, "eval": 1}  # numer ostatniej części, licząc od zera
TAILS = {"dev": 6_000_000, "eval": 1_600_000}  # na końcu archiwum jest spis jego plików


def fetch(name: str, span: str = "") -> bytes:
    command = ["curl", "-sfL", "-m", "180", "-A", AGENT]
    if span:
        command += ["-r", span]
    data = subprocess.run([*command, BASE + name + "/content"], capture_output=True, check=False).stdout
    time.sleep(PAUSE)
    return data


def make_index(folder: pathlib.Path) -> None:
    folder.mkdir(parents=True, exist_ok=True)
    texts = zipfile.ZipFile(io.BytesIO(fetch("FSD50K.metadata.zip")))
    truth = zipfile.ZipFile(io.BytesIO(fetch("FSD50K.ground_truth.zip")))
    clips = {}
    for split, size in TAILS.items():
        about = json.loads(texts.read(f"FSD50K.metadata/{split}_clips_info_FSD50K.json"))
        rows = csv.DictReader(io.StringIO(truth.read(f"FSD50K.ground_truth/{split}.csv").decode()))
        labels = {row["fname"]: row["labels"] for row in rows}
        tail = fetch(f"FSD50K.{split}_audio.zip", f"-{size}")
        at = tail.find(b"PK\x01\x02")
        while at >= 0 and tail[at : at + 4] == b"PK\x01\x02":
            method, packed, full, name_size, extra, note, disk = struct.unpack("<H8xIIHHHH", tail[at + 10 : at + 36])
            (offset,) = struct.unpack("<I", tail[at + 42 : at + 46])
            name = tail[at + 46 : at + 46 + name_size].decode()
            found = re.search(r"/(\d+)\.wav$", name)
            if found and found[1] in about and "zero/1.0" in about[found[1]]["license"]:
                info = about[found[1]]
                clips[found[1]] = {
                    "split": split, "disk": disk, "off": offset, "cs": packed, "us": full, "method": method,
                    "dur": round((full - 44) / 88200, 1), "title": info["title"], "tags": info["tags"],
                    "by": info["uploader"], "lab": labels[found[1]], "lic": info["license"],
                }
            at += 46 + name_size + extra + note
    (folder / "opisy.json").write_text(json.dumps(clips))
    print(f"Nagrań CC0: {len(clips)}")


def search(clips: dict, pattern: str, shortest: float, longest: float, count: int) -> None:
    found = []
    for clip, info in clips.items():
        text = f"{info['title']} {' '.join(info['tags'])} {info['lab']}".lower()
        if shortest <= info["dur"] <= longest and re.search(pattern, text):
            found.append((not re.search(pattern, info["title"].lower()), -info["dur"], clip))
    print(f"Pasuje: {len(found)}")
    for _, length, clip in sorted(found)[:count]:
        info = clips[clip]
        print(f"{clip:>7} {-length:5.1f} s  {info['title'][:60]} | {info['by'][:20]} | {info['lab'][:50]}")


def download(folder: pathlib.Path, clips: dict, clip: str) -> str:
    target = folder / "nagrania" / f"{clip}.wav"
    if target.exists():
        return "już jest"
    if clip not in clips:
        return "nie ma takiego nagrania CC0"
    info = clips[clip]
    is_last = info["disk"] == LAST[info["split"]]
    end = info["off"] + info["cs"] + 400
    if not is_last and end > PART:
        return "leży na granicy dwóch części archiwum, wybierz inne"
    part = f"FSD50K.{info['split']}_audio." + ("zip" if is_last else f"z{info['disk'] + 1:02d}")
    data = fetch(part, f"{info['off']}-{end}")
    if data[:4] != b"PK\x03\x04":
        return "błąd pobierania, spróbuj później"
    name_size, extra = struct.unpack("<HH", data[26:30])
    start = 30 + name_size + extra
    raw = data[start : start + info["cs"]]
    sound = zlib.decompress(raw, -15) if info["method"] == 8 else raw
    if len(sound) != info["us"] or sound[:4] != b"RIFF" or f"/{clip}.wav".encode() not in data[:start]:
        return "plik jest uszkodzony"
    target.parent.mkdir(exist_ok=True)
    target.write_bytes(sound)
    return f"pobrane, {info['dur']} s, {info['title'][:50]}"


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("co", choices=["spis", "szukaj", "pobierz"])
    parser.add_argument("katalog", type=pathlib.Path)
    parser.add_argument("slowa", nargs="*", help="wyrażenie regularne albo numery nagrań")
    parser.add_argument("--od", type=float, default=0.3, help="najkrótsze nagranie w sekundach")
    parser.add_argument("--do", type=float, default=31.0, help="najdłuższe nagranie w sekundach")
    parser.add_argument("--ile", type=int, default=15)
    args = parser.parse_args()
    if args.co == "spis":
        make_index(args.katalog)
        return
    clips = json.loads((args.katalog / "opisy.json").read_text())
    for word in args.slowa:
        if args.co == "szukaj":
            search(clips, word.lower(), args.od, args.do, args.ile)
        else:
            print(word, download(args.katalog, clips, word), flush=True)


if __name__ == "__main__":
    main()
