"""Download and validate offline religious content used by the app.

Run once during development. The app never downloads this content at runtime.
"""
import concurrent.futures
import json
import pathlib
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[1]
DEST = ROOT / 'assets' / 'data'
BASE = 'https://raw.githubusercontent.com/mohammed-2-5/islamic-library-data/master'


def fetch(path):
    target = DEST / path
    target.parent.mkdir(parents=True, exist_ok=True)
    if target.exists() and target.stat().st_size > 50:
        return path, None
    try:
        request = urllib.request.Request(f'{BASE}/{path}', headers={'User-Agent': 'Islamy-offline-content-builder'})
        with urllib.request.urlopen(request, timeout=35) as response:
            body = response.read()
        json.loads(body)
        target.write_bytes(body)
        return path, None
    except Exception as error:
        return path, str(error)


def main():
    paths = [f'quran/chapters/{lang}/{number}.json'
             for lang in ('ar', 'en') for number in range(1, 115)]
    paths += ['tafseer/muyassar.json']
    paths += [f'azkar/{name}.json' for name in (
        'after_prayer', 'azkar-masaa', 'azkar-sabah', 'famous-doaa',
        'food', 'home', 'morning_evening', 'mosque', 'ruqyah-shariah',
        'sleep', 'travel', 'wudu')]
    with concurrent.futures.ThreadPoolExecutor(max_workers=12) as pool:
        results = list(pool.map(fetch, paths))
    errors = [(path, error) for path, error in results if error]
    for path, error in errors:
        print(f'FAILED {path}: {error}')
    print(f'Downloaded/validated {len(paths) - len(errors)}/{len(paths)} files')
    if errors:
        raise SystemExit(1)
    verse_count = 0
    for number in range(1, 115):
        ar = json.loads((DEST / f'quran/chapters/ar/{number}.json').read_text(encoding='utf-8'))
        en = json.loads((DEST / f'quran/chapters/en/{number}.json').read_text(encoding='utf-8'))
        assert ar['id'] == en['id'] == number
        assert len(ar['verses']) == len(en['verses']) == ar['total_verses']
        verse_count += len(ar['verses'])
    assert verse_count == 6236, verse_count
    print(f'Validated {verse_count} verses in 114 surahs')


if __name__ == '__main__':
    main()
