"""Pull the puzzle data out of the web games into print/games/*.json (one file per game)."""
import json, re, sys
G = 'games/assets/biostats-games/'
def grab(path, start_pat):
    s = open(G + path, encoding='utf-8').read()
    m = re.search(start_pat, s); i = m.end() - 1
    obj, _ = json.JSONDecoder().raw_decode(s[i:])
    return obj
conn = grab('connections/biostats_connections.html', r'const PUZZLES=\[')
cw = grab('mincrossword/biostats_crosswords.html', r'<script id="gameData" type="application/json">\{')
st = grab('strands/biostats_strands.html', r'const DATA=\{')
json.dump(conn, open('print/games/connections.json', 'w'), indent=1)
json.dump(cw, open('print/games/crosswords.json', 'w'), indent=1)
json.dump(st, open('print/games/strands.json', 'w'), indent=1)
print(len(conn), len(cw) if cw else None, list(st.keys())[:6])
