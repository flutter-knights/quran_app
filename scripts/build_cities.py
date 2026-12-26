import csv
import gzip
import json
import sys
import unicodedata
import zipfile
from collections import defaultdict
from pathlib import Path

ARABIC = set(range(0x0621, 0x064B)) | {0x0671, 0x067E, 0x0686, 0x0698, 0x06A4, 0x06A9, 0x06AF, 0x06CC}
SMALL_CITY_COUNTRIES = {
    'SA', 'EG', 'AE', 'KW', 'QA', 'BH', 'OM', 'YE', 'IQ', 'SY', 'LB', 'JO',
    'PS', 'SD', 'LY', 'TN', 'DZ', 'MA', 'MR', 'SO', 'DJ', 'KM', 'EH',
}
COUNTRY_NAMES = {
    'IL': ('فلسطين المحتلة', 'Occupied Palestine'),
    'PS': ('فلسطين', 'Palestine'),
}
MIN_POPULATION = 50000
MIN_POPULATION_WITHOUT_ARABIC = 100000
MARKS = {chr(c) for c in (0x200E, 0x200F, 0x061C, 0xFEFF)}


def rows(text):
    return csv.reader(text, delimiter='\t', quoting=csv.QUOTE_NONE)


def is_arabic(name):
    letters = [c for c in name if c.isalpha()]
    return bool(letters) and all(ord(c) in ARABIC for c in letters)


def tidy(name):
    return ''.join(c for c in name if c not in MARKS).strip()


def best_name(options):
    plain = [o for o in options if not any(unicodedata.combining(c) for c in o[1] if c != '\u0651')]
    options = sorted(plain or options)
    chosen = options[0][1]
    names = {name for _, name in options}
    for prefix in ('مدينة ',):
        if chosen.startswith(prefix) and chosen.removeprefix(prefix) in names:
            chosen = chosen.removeprefix(prefix)
    return f'ال{chosen}' if f'ال{chosen}' in names else chosen


def arabic_names(archive, wanted):
    found = defaultdict(list)
    with zipfile.ZipFile(archive) as z, z.open('alternateNamesV2.txt') as raw:
        for line in raw:
            parts = line.decode('utf-8').rstrip('\n').split('\t')
            if parts[2] != 'ar' or int(parts[1]) not in wanted:
                continue
            flags = (parts + [''] * 8)[4:8]
            preferred, short, colloquial, historic = (f == '1' for f in flags)
            name = tidy(parts[3])
            if colloquial or historic or not is_arabic(name):
                continue
            found[int(parts[1])].append(((not preferred, short, int(parts[0])), name))
    return {key: best_name(options) for key, options in found.items()}


def main(cities_zip, names_zip, country_info, admin1, out):
    countries = {}
    with open(country_info, encoding='utf-8') as f:
        for r in rows(line for line in f if not line.startswith('#')):
            if len(r) > 16 and r[16]:
                countries[r[0]] = (r[4], int(r[16]))
    regions = {}
    with open(admin1, encoding='utf-8') as f:
        for r in rows(f):
            regions[r[0]] = (r[1], int(r[3]))
    cities = []
    with zipfile.ZipFile(cities_zip) as z, z.open('cities15000.txt') as raw:
        for r in rows(line.decode('utf-8') for line in raw):
            population = int(r[14] or 0)
            country = r[8]
            if country not in countries or r[7] == 'PPLX':
                continue
            keep = (
                country in SMALL_CITY_COUNTRIES
                or population >= MIN_POPULATION
                or r[7] == 'PPLC'
            )
            if keep:
                cities.append((int(r[0]), r[1], country, r[10], float(r[4]), float(r[5]), population))
    wanted = {c[0] for c in cities}
    wanted |= {g for _, g in countries.values()} | {g for _, g in regions.values()}
    names = arabic_names(names_zip, wanted)

    listed = defaultdict(list)
    dropped = 0
    for geoname, name, country, region, lat, lon, population in cities:
        named = geoname in names and countries[country][1] in names
        if not named and population < MIN_POPULATION_WITHOUT_ARABIC:
            dropped += 1
            continue
        listed[country].append((-population, name, geoname, region, lat, lon))
    result = []
    for country in sorted(listed):
        used = []
        index = {}
        entries = []
        for _, name, geoname, region, lat, lon in sorted(listed[country]):
            key = f'{country}.{region}'
            place = -1
            if key in regions and regions[key][1] in names:
                if key not in index:
                    index[key] = len(used)
                    used.append([names[regions[key][1]], regions[key][0]])
                place = index[key]
            entries.append([names.get(geoname, ''), name, round(lat, 4), round(lon, 4), place])
        en, geoname = countries[country]
        ar, en = COUNTRY_NAMES.get(country, (names.get(geoname, en), en))
        result.append({'code': country, 'ar': ar, 'en': en, 'regions': used, 'cities': entries})
    data = json.dumps(result, ensure_ascii=False, separators=(',', ':')).encode('utf-8')
    Path(out).write_bytes(gzip.compress(data, 9, mtime=0))
    total = sum(len(c['cities']) for c in result)
    print(f'{len(result)} countries, {total} cities, {dropped} without an Arabic name, {len(data)} bytes, {Path(out).stat().st_size} packed')


if __name__ == '__main__':
    main(*sys.argv[1:])
