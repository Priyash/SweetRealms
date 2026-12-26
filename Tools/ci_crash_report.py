"""Prints the heart of every crash report of the app on this Mac: what happened, and the calls that led there."""
import glob, json, os, time
time.sleep(5); found = 0
for path in sorted(glob.glob(os.path.expanduser('~/Library/Logs/DiagnosticReports/**/*.ips'), recursive=True), key=os.path.getmtime):
    if 'SweetRealms' not in os.path.basename(path): continue
    found += 1
    try: r = json.loads(open(path, errors='replace').read().split('\n', 1)[1])
    except Exception as problem: print(path, problem); continue
    print('=== CRASH', os.path.basename(path), r.get('captureTime')); print('CRASH exception', r.get('exception')); print('CRASH termination', r.get('termination')); print('CRASH says', r.get('asi')); images = r.get('usedImages', [])
    threads = r.get('threads', []); k = r.get('faultingThread', 0)
    for f in (r.get('lastExceptionBacktrace') or [])[:40]: print('CRASH before', images[f['imageIndex']].get('name'), f.get('symbol'), f.get('sourceFile', ''), f.get('sourceLine', ''))
    for f in (threads[k]['frames'] if k < len(threads) else [])[:60]: print('CRASH frame', images[f['imageIndex']].get('name'), f.get('symbol'), f.get('sourceFile', ''), f.get('sourceLine', ''))
print('CRASH reports:', found)
