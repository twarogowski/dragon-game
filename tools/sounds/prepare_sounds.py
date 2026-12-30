"""Przygotowuje dźwięki do gry z nagrań na licencji CC0.

Przycina nagrania, wyrównuje głośność, skleja pętle bez trzasku i zapisuje je w assets/sounds/
razem ze spisem źródeł w README.md. Potrzebuje ffmpeg, a także katalogu z nagraniami <id>.wav
oraz pliku z opisami (<id>: tytuł, autor, licencja). Oba tworzy find_sounds.py.

    uv run --with numpy --with scipy tools/sounds/prepare_sounds.py nagrania/ opisy.json [nazwa ...]

Z nazwami robi tylko te dźwięki i zostawia resztę, więc wystarczą nagrania do nich potrzebne.
"""

import json
import pathlib
import subprocess
import sys
import wave

import numpy as np
from scipy import signal

RATE = 44100
CC0 = "http://creativecommons.org/publicdomain/zero/1.0/"
OUT = pathlib.Path(__file__).resolve().parents[2] / "assets" / "sounds"
HEAD = """# Dźwięki

Wszystkie nagrania mają licencję [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/deed.pl): wolno ich używać i zmieniać je bez pytania. Autorzy publikują je na [Freesound](https://freesound.org), a my wzięliśmy je ze zbioru [FSD50K](https://zenodo.org/records/4060432) (E. Fonseca i in., Music Technology Group, Universitat Pompeu Fabra; zbiór jako całość: CC BY 4.0). Licencję każdego nagrania sprawdza skrypt.

Plików nie edytujemy ręcznie. Przycina je, wyrównuje i skleja w pętle `tools/sounds/prepare_sounds.py`. Dźwięk `goose_1` i `goose_2` to dwie odmiany dźwięku `goose`; gra losuje jedną z nich.

| Plik | Tytuł nagrania | Autor | Źródło | Licencja |
|---|---|---|---|---|
"""

# nazwa: (id nagrania, początek w s, długość w s, wysokość; 0,5 to dwa razy niżej i wolniej)
LOOPS = {
    "boat_creak": ("73257", 1, 17, 1),
    "sail_flap": ("280205", 0.3, 9, 0.85),
    "portal_hum": ("119009", 1, 24, 0.7),
    "sea": ("400660", 5, 22, 1),
    "wind": ("344887", 0.5, 18.5, 0.8),
    "cold_wind": ("327771", 1, 22, 1),
    "flight_wind": ("380941", 10, 9, 1),
    "rain": ("189337", 0.2, 8.5, 1),
    "river": ("402993", 2, 20, 1),
    "lava": ("343743", 2, 14, 0.5),
    "campfire": ("370938", 1, 16, 1),
    "birds": ("427085", 1, 22, 1),
    "tropical_birds": ("222635", 1, 24, 1),
    "jungle": ("414398", 1, 20, 1),
    "jungle_night": ("151776", 1, 22, 1),
    "swamp": ("274216", 2, 24, 1),
    "crickets": ("317445", 2, 16, 1),
    "fire_breath": ("176724", 0.5, 5.5, 0.8),
    "sparks": ("396240", 0.1, 4.2, 1),
    "ukulele": ("383023", 1.19, 9.24, 1),
    "cave": ("343741", 1, 24, 1),
    "cave_wet": ("392668", 1, 18, 1),
    "gas_breath": ("382718", 5, 5, 0.9),
    "hypnosis": ("421829", 0.6, 5.2, 0.9),
}
SHOTS = {
    "oar_1": ("391969", 0.2, 1.0, 1),
    "oar_2": ("391969", 3.3, 1.0, 1),
    "oar_3": ("391969", 4.4, 0.9, 1),
    "cannon_1": ("186949", 0, 3.0, 0.9),
    "cannon_2": ("186930", 0.03, 2.4, 0.9),
    "cannon_3": ("186929", 0, 2.3, 0.85),
    "splash": ("250317", 0.1, 1.2, 0.9),
    "portal_wake": ("351408", 1, 3.6, 0.8),
    "portal_turn": ("170671", 0, 1.8, 1.2),
    "portal_pass": ("235463", 0, 3.5, 1.1),
    "roar_1": ("320345", 2.95, 2.6, 0.8),
    "roar_2": ("410343", 1.1, 3.6, 0.85),
    "roar_3": ("429124", 0.15, 1.4, 0.6),
    "dragon_hiss": ("276577", 0, 1.05, 1),
    "wing_1": ("325261", 0.6, 0.5, 0.6),
    "wing_2": ("273843", 1.28, 0.3, 0.5),
    "wing_3": ("273843", 2.46, 0.32, 0.5),
    "land": ("71274", 0, 0.6, 0.5),
    "dragon_step": ("348243", 0, 0.35, 0.8),
    "step_grass_1": ("381194", 3.38, 0.24, 1),
    "step_grass_2": ("381194", 7.7, 0.24, 1),
    "step_grass_3": ("381194", 3.18, 0.18, 1),
    "step_snow_1": ("379207", 0.44, 0.32, 1),
    "step_snow_2": ("379207", 1.76, 0.3, 1),
    "step_snow_3": ("379207", 8.26, 0.24, 1),
    "step_water": ("243519", 1.0, 0.45, 1),
    "fish": ("243519", 1.4, 0.8, 1),
    "big_splash": ("243519", 0.95, 2.4, 0.5),
    "geyser": ("182359", 9, 3.2, 0.8),
    "ignite": ("182119", 0.4, 3.6, 0.8),
    "firework": ("336008", 0.2, 2.0, 1),
    "punch_1": ("209627", 0.1, 0.4, 1),
    "punch_2": ("209392", 0.1, 0.4, 0.9),
    "whoosh_1": ("273843", 0.5, 0.25, 1),
    "whoosh_2": ("273843", 1.7, 0.3, 1),
    "thunder_1": ("253953", 0.4, 9, 1),
    "thunder_2": ("434126", 1.6, 9, 1),
    "thunder_3": ("347853", 0.5, 9, 1),
    "wolf_growl_1": ("395921", 1, 2.2, 1),
    "wolf_growl_2": ("372533", 0, 2.0, 0.8),
    "wolf_howl_1": ("220104", 1.2, 6.8, 1),
    "wolf_howl_2": ("220105", 1.6, 6.0, 1),
    "bear_growl": ("341178", 5.7, 2.1, 0.7),
    "panther_growl": ("270383", 1.1, 1.6, 1),
    "crocodile_growl": ("253945", 0, 2.5, 0.9),
    "goose_1": ("389302", 2.4, 2.6, 1),
    "goose_2": ("389302", 6.6, 1.1, 1),
    "goose_3": ("407490", 8.1, 2.9, 1),
    "gull_1": ("73497", 0.3, 1.7, 1),
    "gull_2": ("73497", 1.95, 1.6, 1),
    "gull_3": ("75195", 0.1, 0.7, 1),
    "parrot_1": ("66524", 0, 0.95, 1),
    "parrot_2": ("66524", 1.2, 2.4, 1),
    "songbird": ("182507", 1.5, 1.7, 1),
    "eagle": ("39338", 3.1, 1.85, 1),
    "elk_1": ("263487", 0.7, 2.8, 1),
    "elk_2": ("263488", 1.0, 2.4, 1),
    "frog_1": ("377109", 0.35, 0.8, 1),
    "frog_2": ("391520", 0, 1.15, 1),
    "frog_3": ("391520", 3.1, 0.7, 1),
    "viking_shout_1": ("249807", 0.4, 1.5, 1),
    "viking_shout_2": ("156510", 0, 1.6, 0.9),
    "warrior_shout_1": ("416537", 0, 1.2, 1),
    "warrior_shout_2": ("340363", 0, 1.6, 1),
    "cheer_1": ("400590", 0, 2.6, 1),
    "cheer_2": ("403057", 0.2, 2.6, 1),
    "laugh": ("166133", 0.2, 2.7, 0.9),
    "ow_1": ("416545", 0, 0.8, 1),
    "ow_2": ("416538", 0, 0.7, 1),
    "coins": ("347229", 0.6, 0.9, 1),
    "potion": ("217206", 1, 0.8, 1.3),
    "gust": ("325261", 0.68, 0.55, 0.4),
    "shield": ("72621", 0, 2.4, 1),
    "freeze": ("101734", 0, 1.2, 1.2),
    "level_up": ("397353", 0, 1.7, 1),
    "quest_done": ("256128", 0.2, 3.8, 1),
    "magic": ("246253", 0.8, 3.2, 1),
    # lochy: mechanizmy, kroki i miecz
    "step_stone_1": ("138095", 1.38, 0.28, 1),
    "step_stone_2": ("138095", 1.98, 0.28, 1),
    "step_stone_3": ("138095", 3.21, 0.28, 1),
    "step_wood_1": ("407450", 3.2, 0.28, 1),
    "step_wood_2": ("407450", 4.9, 0.28, 1),
    "step_wood_3": ("407450", 5.45, 0.28, 1),
    "step_wet_1": ("404472", 5.19, 0.3, 1),
    "step_wet_2": ("404472", 6.21, 0.3, 1),
    "step_wet_3": ("404472", 3.72, 0.3, 1),
    "sword_hit_1": ("326848", 0, 0.6, 1),
    "sword_hit_2": ("326850", 0, 0.6, 1),
    "sword_hit_3": ("326838", 0, 0.8, 1),
    "stone_door": ("340608", 1.2, 0.9, 0.4),
    "lever": ("386173", 0.08, 0.5, 0.8),
    "chest": ("323554", 1.2, 1.1, 0.9),
    "rubble_1": ("204110", 2.25, 1.4, 0.6),
    "rubble_2": ("348032", 1.05, 1.8, 0.8),
    # potwory: głos, trafienie i rozpad
    "bones_1": ("202102", 0.8, 1.3, 1),
    "bones_2": ("202102", 2.45, 1.4, 1),
    "bone_hit_1": ("249811", 1.0, 0.35, 1),
    "bone_hit_2": ("249811", 3.57, 0.35, 1),
    "bones_fall": ("202102", 3.6, 1.6, 0.8),
    "king_laugh_1": ("405613", 4.3, 2.3, 0.9),
    "king_laugh_2": ("337164", 0.2, 2.6, 1),
    "lava_growl_1": ("352904", 4.3, 1.1, 0.8),
    "lava_growl_2": ("352904", 1.6, 1.0, 0.8),
    "sizzle": ("382718", 1.8, 1.4, 1),
    "stone_hit_1": ("381156", 0.12, 0.3, 1),
    "stone_hit_2": ("204110", 0.6, 0.3, 0.8),
    "magma_roar_1": ("53760", 0.1, 2.1, 0.65),
    "magma_roar_2": ("53760", 4.2, 1.6, 0.65),
    "golem_1": ("390858", 0.2, 0.7, 0.5),
    "golem_2": ("390858", 1.0, 0.7, 0.5),
    "stone_guard_1": ("351408", 1, 0.8, 0.4),
    "stone_guard_2": ("340608", 0.3, 0.8, 0.5),
    "ghost_1": ("431980", 0.3, 2.2, 1),
    "ghost_2": ("10342", 0.2, 1.8, 0.8),
    "ice_hit_1": ("262634", 1.35, 0.3, 0.9),
    "ice_hit_2": ("177214", 1.3, 0.35, 1.2),
    "ice_break": ("177214", 1.0, 1.3, 0.9),
    "jarl_1": ("202072", 0.3, 2.2, 0.85),
    "jarl_2": ("202066", 3.5, 2.6, 0.85),
    "mole_1": ("157890", 0.15, 1.1, 1),
    "mole_2": ("157890", 2.65, 1.0, 1),
    "mole_down": ("157890", 3.9, 1.2, 0.7),
    "spider_1": ("269111", 0.9, 1.0, 1.4),
    "spider_2": ("146960", 1.2, 0.9, 1.3),
    "spider_queen_1": ("340940", 0.2, 1.5, 0.8),
    "spider_queen_2": ("413824", 0, 1.1, 0.55),
    "squish_1": ("148972", 0, 0.6, 1),
    "squish_2": ("209576", 0.05, 0.35, 1),
    "slime_1": ("167454", 2.3, 0.8, 0.9),
    "slime_2": ("167454", 3.3, 0.7, 0.9),
    "slime_pop": ("209576", 0.45, 0.6, 0.7),
    "bog_roar_1": ("345731", 0.7, 1.1, 0.7),
    "bog_roar_2": ("167454", 0.9, 1.7, 0.45),
}
# Melodie z jednego dźwięku. nazwa: (id, początek, długość dźwięku, czy pętla, nuty, całość w s)
# Nuta to: kiedy w s, wysokość, głośność.
TUNES = {
    "ring": ("373583", 0, 1.2, False, [(0, 2, 0.8), (0.09, 2.52, 0.8), (0.18, 3, 1)], 0.8),
    "whistle": ("373290", 0.3, 0.55, False, [(0, 1.2, 0.8), (0.3, 1.8, 1), (0.62, 1.35, 0.8)], 1.1),
    "drums": (
        "369394",
        0,
        1.5,
        True,
        [
            (0, 1, 1), (0.6, 1, 0.5), (0.9, 1.5, 0.6), (1.2, 1, 0.9), (2.1, 1.5, 0.5),
            (2.4, 1, 1), (3.0, 1, 0.5), (3.3, 1.5, 0.6), (3.6, 1, 0.9), (3.9, 1.5, 0.5), (4.2, 1.5, 0.7),
        ],
        4.8,
    ),
}


# Muzyka przenika się krótko, żeby nie zgubić rytmu.
FADES = {"ukulele": 0.04}
# Od ilu Hz zostawić dźwięk, gdy nagranie buczy; w pozostałych wystarczy odciąć najniższy dudniący bas.
HIGHPASS = {
    "jungle": 250, "jungle_night": 600, "tropical_birds": 400, "birds": 400, "swamp": 200,
    "crickets": 800, "songbird": 1500, "eagle": 900, "elk_1": 700, "elk_2": 700, "parrot_1": 500,
    "parrot_2": 500, "gull_1": 500, "gull_2": 500, "gull_3": 500, "river": 120, "lava": 60,
    "campfire": 200, "wolf_howl_1": 200, "wolf_howl_2": 200, "sparks": 400,
    "cave": 150, "cave_wet": 150, "gas_breath": 200, "golem_1": 80, "golem_2": 80, "step_stone_1": 90,
    "step_stone_2": 90, "step_stone_3": 90, "ghost_1": 150, "ghost_2": 120, "spider_2": 400,
}  # fmt: skip


def read(folder: pathlib.Path, clip: str) -> np.ndarray:
    with wave.open(str(folder / f"{clip}.wav")) as file:
        assert file.getframerate() == RATE and file.getsampwidth() == 2, clip
        data = np.frombuffer(file.readframes(file.getnframes()), "<i2")
        return data.reshape(-1, file.getnchannels()).mean(1) / 32768


def cut(
    sound: np.ndarray, start: float, length: float, pitch: float, low: float = 45
) -> np.ndarray:
    part = sound[int(start * RATE) : int((start + length) * RATE)]
    part = signal.sosfiltfilt(signal.butter(2, low, "highpass", fs=RATE, output="sos"), part)
    if pitch != 1.0:
        part = signal.resample_poly(part, 1000, round(1000 * pitch))
    return part


def loudness(sound: np.ndarray) -> float:
    """Głośność najgłośniejszych fragmentów po 0,2 s."""
    size = min(int(0.2 * RATE), len(sound))
    count = len(sound) // size
    power = (sound[: count * size].reshape(count, size) ** 2).mean(1)
    return float(np.sqrt(np.sort(power)[-max(1, count // 4) :].mean()))


def level(sound: np.ndarray, target_db: float) -> np.ndarray:
    sound = sound * (10 ** (target_db / 20) / loudness(sound))
    knee = 0.7  # szczyty ponad tym progiem łagodnie się spłaszczają
    over = np.abs(sound) > knee
    sound[over] = np.sign(sound[over]) * (
        knee + (0.95 - knee) * np.tanh((np.abs(sound[over]) - knee) / (0.95 - knee))
    )
    return sound


def make_loop(sound: np.ndarray, fade: float) -> np.ndarray:
    """Koniec przenika się z początkiem, więc pętla nie ma szwu."""
    size = int(fade * RATE)
    ramp = np.linspace(0, np.pi / 2, size)
    head = sound[:size] * np.sin(ramp) + sound[-size:] * np.cos(ramp)
    return np.concatenate([head, sound[size:-size]])


def play_tune(sound: np.ndarray, notes: list, length: float, is_loop: bool) -> np.ndarray:
    size = int(length * RATE)
    song = np.zeros(size)
    for start, pitch, volume in notes:
        note = signal.resample_poly(sound, 1000, round(1000 * pitch)) * volume
        note = fade_edges(note, 0.003, 0.2)
        spots = int(start * RATE) + np.arange(len(note))
        if is_loop:  # ostatnie nuty wybrzmiewają na początku następnego powtórzenia
            spots %= size
        keep = spots < size
        np.add.at(song, spots[keep], note[keep])
    return song


def fade_edges(sound: np.ndarray, start: float, end: float) -> np.ndarray:
    first, last = int(start * RATE), min(int(end * RATE), len(sound) // 2)
    sound[:first] *= np.linspace(0, 1, first)
    sound[-last:] *= np.linspace(1, 0, last) ** 1.5
    return sound


def save(name: str, sound: np.ndarray) -> None:
    data = (np.clip(sound, -1, 1) * 32767).astype("<i2").tobytes()
    command = f"ffmpeg -v error -y -f s16le -ar {RATE} -ac 1 -i - -c:a libvorbis -q:a 3 -bitexact"
    subprocess.run([*command.split(), str(OUT / f"{name}.ogg")], input=data, check=True)


def main() -> None:
    folder, notes = pathlib.Path(sys.argv[1]), json.loads(pathlib.Path(sys.argv[2]).read_text())
    OUT.mkdir(parents=True, exist_ok=True)
    wanted = set(sys.argv[3:])
    recipes_all = LOOPS | SHOTS | TUNES
    assert wanted <= set(recipes_all), f"Nieznane dźwięki: {wanted - set(recipes_all)}"
    rows = {}
    if wanted:  # spis pozostałych dźwięków zostaje
        for line in (OUT / "README.md").read_text().splitlines(keepends=True):
            if line.startswith("| `"):
                rows[line.split("`")[1]] = line

    def finish(name: str, clip: str, sound: np.ndarray) -> None:
        save(name, sound)
        title = notes[clip]["title"].replace("|", "/").strip()
        link = f"https://freesound.org/s/{clip}/"
        rows[name] = f"| `{name}` | {title} | {notes[clip]['by']} | {link} | CC0 |\n"

    chosen = {n: r for n, r in recipes_all.items() if not wanted or n in wanted}
    for name, clip in [(n, r[0]) for n, r in chosen.items()]:
        assert notes[clip]["lic"] == CC0, f"{name}: nagranie {clip} nie ma licencji CC0"
    for recipes, is_loop in ((LOOPS, True), (SHOTS, False)):
        for name, (clip, start, length, pitch) in recipes.items():
            if name not in chosen:
                continue
            sound = cut(read(folder, clip), start, length, pitch, HIGHPASS.get(name, 45))
            if is_loop:
                sound = level(make_loop(sound, FADES.get(name, min(2.0, len(sound) / RATE / 4))), -20)
            else:
                sound = fade_edges(level(sound, -15), 0.004, 0.25)
            finish(name, clip, sound)
    for name, (clip, start, length, is_loop, tune, total) in TUNES.items():
        if name not in chosen:
            continue
        song = play_tune(cut(read(folder, clip), start, length, 1), tune, total, is_loop)
        song = level(song, -18)
        finish(name, clip, song if is_loop else fade_edges(song, 0.003, 0.25))
    (OUT / "README.md").write_text(HEAD + "".join(rows[name] for name in sorted(rows)))
    print(f"Gotowe: {len(chosen)} dźwięków")


if __name__ == "__main__":
    main()
