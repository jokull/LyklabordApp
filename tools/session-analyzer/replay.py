#!/usr/bin/env python3
"""Build a private, standalone keyboard-state viewer from DEBUG dogfood JSONL."""
import argparse
import json
from pathlib import Path


def load_records(directory, build=None):
    records = []
    for path in sorted(Path(directory).glob('dogfood-*-kb.jsonl')):
        for line in path.read_text().splitlines():
            try:
                record = json.loads(line)
            except json.JSONDecodeError:
                continue  # tolerate a truncated final append after process termination
            if build is None or record.get('buildID') == build:
                records.append(record)
    return sorted(records, key=lambda r: r['t'])


def render(records):
    # Script-safe JSON: typed text must never become HTML or close the script.
    payload = json.dumps(records, ensure_ascii=True).replace('<', r'\u003c').replace('>', r'\u003e').replace('&', r'\u0026')
    return TEMPLATE.replace('__DATA__', payload)


TEMPLATE = '''<!doctype html><html lang="en"><meta charset="utf-8">
<title>Lyklaborð · Developer typing replay</title>
<style>
:root{color-scheme:light dark;font:15px system-ui}body{max-width:1000px;margin:32px auto;padding:0 20px}header{display:flex;gap:14px;align-items:center;flex-wrap:wrap}h1{font-size:24px}select,button{font:inherit;padding:8px}#context{white-space:pre-wrap;overflow-wrap:anywhere;padding:20px;border:1px solid #888;border-radius:12px;min-height:60px}#bar{display:flex;gap:8px;margin:16px 0}#bar span{flex:1;border:1px solid #888;border-radius:8px;padding:12px;text-align:center}#bar .armed{background:#1769c2;color:white}svg{width:100%;max-height:340px;background:#85858a;border-radius:12px}rect{fill:#eee;stroke:#777}svg text{fill:#111;text-anchor:middle;font-size:15px}circle{fill:#e44739;opacity:.8}input{width:100%;margin:20px 0}pre{white-space:pre-wrap;overflow-wrap:anywhere}#issues{color:#df7134}small{color:#888}#events{max-height:180px;overflow:auto;display:flex;gap:6px;flex-wrap:wrap}#events button{font-size:12px}
</style><h1>Developer typing replay</h1>
<header><label>Build <select id="build"></select></label><label><input id="friction" type="checkbox" style="width:auto"> Likely friction only</label><button id="previous">←</button><button id="next">→</button></header>
<p><small>Reconstructed measured key cells and engine suggestions, sampled at request time. Not a screen recording. Text is bounded proxy context; host apps and full documents are unavailable. Friction markers are heuristics, not confirmed bugs. Files stay in this page.</small></p>
<div id="events"></div><input id="seek" type="range" min="0" value="0"><div id="meta"></div><p id="issues"></p><div id="context"></div><div id="bar"></div><svg id="keyboard"></svg><pre id="details"></pre>
<script>
const all=__DATA__;
const surfaces=new Map();
for(const r of all){if(r.surface)surfaces.set(r.sid,r.surface);else r.surface=surfaces.get(r.sid)}
const el=id=>document.getElementById(id), ns='http://www.w3.org/2000/svg';
// A short run of deletions is more informative than a single backspace per pass.
for(let i=0;i<all.length;i++){
 const r=all[i];r.issues=r.issues||[];
 let n=0;for(let j=i;j>=0&&r.t-all[j].t<1.5&&r.sid===all[j].sid;j--)n+=all[j].backspaces||0;
 if(n>=3&&!r.issues.includes('backspace-burst'))r.issues.push('backspace-burst');
}
for(const b of [...new Set(all.map(r=>r.buildID||'unknown'))]){const o=document.createElement('option');o.value=b;o.textContent=b;el('build').append(o)}
let rows=[];
function svg(tag,attrs,text){const e=document.createElementNS(ns,tag);for(const[k,v]of Object.entries(attrs))e.setAttribute(k,v);if(text!==undefined)e.textContent=text;el('keyboard').append(e)}
function draw(){
 const r=rows[+el('seek').value];for(const id of ['bar','keyboard'])el(id).replaceChildren();
 if(!r){el('meta').textContent='No matching passes';el('context').textContent='';el('issues').textContent='';el('details').textContent='';return}
 el('meta').textContent=new Date(r.t*1000).toISOString()+' · '+r.sid+' · pass '+(+el('seek').value+1)+' / '+rows.length;
 el('context').textContent=r.window+'▏'+(r.afterCursor||'');
 el('issues').textContent=r.issues.join(' · ');
 for(const s of r.bar||[]){const e=document.createElement('span');e.textContent=s.text+(s.vb?' (literal)':'');if(s.ac)e.className='armed';el('bar').append(e)}
 const keys=r.surface?.keys||[];let w=1,h=1;
 for(const k of keys){w=Math.max(w,k.x+k.width);h=Math.max(h,k.y+k.height);svg('rect',{x:k.x+1,y:k.y+1,width:Math.max(0,k.width-2),height:Math.max(0,k.height-2),rx:5});svg('text',{x:k.x+k.width/2,y:k.y+k.height/2+5},k.label)}
 el('keyboard').setAttribute('viewBox',`0 0 ${w} ${h}`);
 for(const tap of r.taps||[]){const k=keys.find(k=>k.label===tap.c);if(k)svg('circle',{cx:k.x+k.width*(.5+tap.dx),cy:k.y+k.height*(.5+tap.dy),r:5})}
 el('details').textContent=JSON.stringify({applied:r.applied,backspaces:r.backspaces,pIS:r.pIS,engineMs:r.durationMs,keyboardType:r.surface?.keyboardType,appearance:r.surface?.appearance,selectedText:r.selectedText,taps:r.taps},null,2);

}
function filter(){rows=all.filter(r=>(r.buildID||'unknown')===el('build').value&&(!el('friction').checked||r.issues.length));el('seek').max=Math.max(0,rows.length-1);el('seek').value=0;el('events').replaceChildren();rows.forEach((r,i)=>{if(!r.issues.length)return;const b=document.createElement('button');b.textContent=new Date(r.t*1000).toISOString().slice(11,23)+' '+r.issues.join(', ');b.onclick=()=>{el('seek').value=i;draw()};el('events').append(b)});draw()}
el('build').onchange=filter;el('friction').onchange=filter;el('seek').oninput=draw;
el('previous').onclick=()=>{el('seek').stepDown();draw()};el('next').onclick=()=>{el('seek').stepUp();draw()};filter();
</script></html>'''


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('sessions', nargs='?', default=str(Path(__file__).parent / 'sessions'))
    parser.add_argument('--build', help='Exact extension build ID to load')
    parser.add_argument('--output', type=Path, help='Private HTML output (default: sessions/replay.html)')
    args = parser.parse_args()
    output = args.output or Path(args.sessions) / 'replay.html'
    records = load_records(args.sessions, args.build)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(render(records))
    print(f'{len(records)} passes → {output}')


if __name__ == '__main__':
    main()
