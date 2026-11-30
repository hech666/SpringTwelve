#!/usr/bin/env python3
"""CI A/B: same toolchain/path/version, old guards vs size refactor, Os vs Oz."""
from pathlib import Path
import os,sys,json,hashlib,tarfile,io,urllib.request,subprocess,shutil,tempfile,struct
R=Path(__file__).resolve().parents[1]
sha=lambda b:hashlib.sha256(b).hexdigest()
pin=json.loads((R/'docs/guard-size-baseline.json').read_text())
REPORT=R/'artifacts/SizeOptimization';REPORT.mkdir(parents=True,exist_ok=True)
with urllib.request.urlopen('https://codeload.github.com/hech666/SpringTwelve/tar.gz/'+pin['commit'],timeout=120) as response:
    archive=response.read()
original={}
with tarfile.open(fileobj=io.BytesIO(archive),mode='r:gz') as t:
    for m in t:
        rel='/'.join(Path(m.name).parts[1:])
        if rel in pin['files']:
            b=t.extractfile(m).read();assert sha(b)==pin['files'][rel],('baseline hash mismatch',rel)
            original[rel]=b
assert set(original)==set(pin['files'])
optimized={n:(R/n).read_bytes() for n in original}
version=os.environ['PACKAGE_VERSION']
rows=[]
def payload(path):
    b=path.read_bytes();assert b[:8]==b'!<arch>\n';p=8;data=None
    while p<len(b):
        h=b[p:p+60];size=int(h[48:58]);n=h[:16].decode().strip().rstrip('/');p+=60
        if n.startswith('data.tar'):data=b[p:p+size]
        p+=size+size%2
    assert data is not None
    with tarfile.open(fileobj=io.BytesIO(data),mode='r:*') as t:
        return {m.name.removeprefix('./'):(m,t.extractfile(m).read() if m.isfile() else None) for m in t}

def text_bytes(data):
    assert data[:4]==b'\xcf\xfa\xed\xfe'
    p=32;total=0
    for _ in range(struct.unpack_from('<I',data,16)[0]):
        cmd,size=struct.unpack_from('<II',data,p)
        if cmd==0x19:
            for i in range(struct.unpack_from('<I',data,p+64)[0]):
                section=p+72+i*80
                if data[section:section+16].split(b'\0',1)[0]==b'__text':
                    total+=struct.unpack_from('<Q',data,section+40)[0]
        assert size>=8;p+=size
    assert total>0
    return total

with tempfile.TemporaryDirectory(prefix='haoge-size-') as td:
    temp=Path(td)
    try:
        for label,opt,files in [('baseline51-os','s',original),('refactor-os','s',optimized),('refactor-oz','z',optimized)]:
            for name,b in files.items():(R/name).write_bytes(b)
            for p in (R/'packages').glob('*.deb'):p.unlink()
            env=os.environ.copy();env['HAOGE_SPRINGTWELVE_GUARD_OPT']=opt;env['PACKAGE_VERSION']=version
            print('SIZE COMPARISON BUILD',label,'version',version,flush=True)
            subprocess.run(['sh','build.sh','roothide'],cwd=R,env=env,check=True)
            debs=list((R/'packages').glob('*.deb'));assert len(debs)==1
            deb=debs[0]
            subprocess.run([sys.executable,'scripts/verify-package.py',str(deb)],cwd=R,check=True)
            folder=temp/label;folder.mkdir()
            shutil.copy2(deb,folder/deb.name)
            shutil.copytree(R/'artifacts/RealtimeRelink',folder/'RealtimeRelink')
            (REPORT/(label+'.deb')).write_bytes(deb.read_bytes())
            entries=payload(deb);name=next(n for n in entries if n.endswith('/HaogeSpringTwelve.dylib'))
            rows.append({'variant':label,'guard_optimization':'-O'+opt,'package_bytes':deb.stat().st_size,'main_dylib_bytes':len(entries[name][1]),'main_text_bytes':text_bytes(entries[name][1]),'package_sha256':sha(deb.read_bytes()),'payload_paths':len(entries)})
            print('SIZE RESULT',json.dumps(rows[-1]),flush=True)
    finally:
        for name,b in optimized.items():(R/name).write_bytes(b)
    assert all((R/n).read_bytes()==b for n,b in optimized.items())
    candidates=rows[1:]
    winner=min(candidates,key=lambda r:(r['package_bytes'],r['main_dylib_bytes']))
    base=rows[0]
    result={'baseline_commit':pin['commit'],'same_package_version':version,'same_source_paths_and_toolchain':True,'source_restored_after_comparison':True,'variants':rows,'selected':winner['variant'],'selected_guard_optimization':winner['guard_optimization'],'package_saving_bytes_vs_baseline':base['package_bytes']-winner['package_bytes'],'main_saving_bytes_vs_baseline':base['main_dylib_bytes']-winner['main_dylib_bytes'],'text_saving_bytes_vs_baseline':base['main_text_bytes']-winner['main_text_bytes'],'device_tested':False}
    (REPORT/'Comparison.json').write_text(json.dumps(result,indent=2)+'\n')
    assert result['package_saving_bytes_vs_baseline']>0,'No smaller package: do not label as size optimized'
    assert result['main_saving_bytes_vs_baseline']>0 or result['text_saving_bytes_vs_baseline']>0,'No real code shrink: packaging alone is not source optimization'
    selected=temp/winner['variant']
    for p in (R/'packages').glob('*.deb'):p.unlink()
    final=next(selected.glob('*.deb'));shutil.copy2(final,R/'packages'/final.name)
    shutil.rmtree(R/'artifacts/RealtimeRelink')
    shutil.copytree(selected/'RealtimeRelink',R/'artifacts/RealtimeRelink')
    # Frozen resources/modes and all non-main binaries must remain the same size.
    baseline=payload(temp/'baseline51-os'/final.name);chosen=payload(final)
    assert set(baseline)==set(chosen)
    for name,(meta,data) in chosen.items():
        bm,bb=baseline[name]
        assert (meta.type,meta.mode,meta.uid,meta.gid,meta.linkname)==(bm.type,bm.mode,bm.uid,bm.gid,bm.linkname),name
        if name.endswith('/HaogeSpringTwelve.dylib'):continue
        if data is not None and data.startswith(b'\xcf\xfa\xed\xfe'):assert len(data)==len(bb),name
        else:assert data==bb,('non-main resource changed',name)
    print('PASS measured size optimization',json.dumps(result),flush=True)
