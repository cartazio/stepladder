from pathlib import Path
import re,sys
here=Path(__file__).resolve().parent
root=here.parents[2]
stock=Path(sys.argv[1])/'Stepladder'
out=Path(sys.argv[2])
domain=(stock/'AP214.hs').read_text()
shapes=[tuple(map(int,x.split())) for x in (here.parent/'shapes.txt').read_text().splitlines()]
entities={k:int(i) for schema,k,i in (x.split() for x in (here.parent/'entities.txt').read_text().splitlines()) if schema=='ap214e3'}
decs=re.findall(r'^-- (\w+)\ndata (\w+) = \2(.*?)(?=\n\n|\Z)',domain,re.M|re.S)
aliases=dict(re.findall(r'^newtype (\w+) = \1 \((.*)\)$',domain,re.M))
enums=set(re.findall(r'^data (\w+)\n(?:(?!\n\n).)*?P.Enum, P.Bounded',domain,re.M|re.S))
def classify(t):
    while t in aliases: t=aliases[t]
    if t.startswith('M.Ref ') or t=='I.Int64': return 'i'
    if t=='P.Double': return 'd'
    if t in enums or t in ['M.Logical','P.Bool']:return 'e'
    return 'h'
def fields(body):return re.findall(r':: .*?!\((.*)\)',body)

from string import Template as T
from shutil import copyfile
src=stock/'AP214'
assert len(decs)==len(entities)==915 and len(shapes)==79
assert {k for k,n,b in decs}==set(entities)
dispatch=(src/'Dispatch.hs').read_text()
tags=dispatch[dispatch.index('data Entity a where'):dispatch.index('data SomeEntity where')]
assert len(re.findall(' :: Entity Domain.',tags))==len(decs)
stamp=tags.replace('Domain.','')+'data Stamp where\n  Named :: Entity a -> Stamp\n  Complex :: Stamp\n'
def arr(t):
    return 'prim' if t.startswith('A.PrimArray ') else 'small' if t.startswith('S.SmallArray ') else 'heap'
def slot(t,x):
    return {'h':'Q.'+arr(t)+' '+x, 'i':'P.fromIntegral (C.coerce '+x+' :: I.Int64)', 'd':'P.fromIntegral (Flt.castDoubleToWord64 (C.coerce '+x+'))','e':'P.fromIntegral (P.fromEnum '+x+')'}[classify(t)]
def read(t):
    return {'h':'Q.from'+arr(t).capitalize(),'i':'C.coerce P.. (P.fromIntegral :: P.Word -> I.Int64)','d':'C.coerce P.. Flt.castWord64ToDouble P.. P.fromIntegral','e':'P.toEnum P.. P.fromIntegral'}[classify(t)]
def parts(k,b):
    ts=fields(b);i=entities[k];w,h=shapes[i]
    order=sorted(range(len(ts)),key=lambda j:classify(ts[j])!='h')
    assert len(ts)==w+h and sum(classify(t)=='h' for t in ts)==h,(k,ts)
    return ts,i,order
def ent(k,n,b):
    ts,i,order=parts(k,b)
    xs=['x%d'%j for j in range(len(ts))]
    return T('''-- $k
newtype $n = R$n L.S$i
pattern $n :: $sig
pattern $n $args <- R$n (L.S$i _ $views) where
  $n $strict = R$n (L.S$i (U.unsafeCoerce (Named Is$n)) $actual)
{-# COMPLETE $n #-}
''').substitute(k=k,n=n,i=i,sig=' -> '.join(ts+[n]),args=' '.join(xs),strict=' '.join('!'+x for x in xs),views=' '.join('('+read(ts[j])+' -> '+xs[j]+')' for j in order),actual=' '.join('('+slot(ts[j],xs[j])+')' for j in order))
imports='''import qualified Layout as L
import qualified Slots as Q
import qualified Unsafe.Coerce as U
import qualified GHC.Float as Flt
import qualified Data.Coerce as C
import qualified Prelude as P'''
def domainSource():
    s=domain.split('-- ABS_FUNCTION\n')[0]
    s='{-# LANGUAGE GADTs, PatternSynonyms, BangPatterns, ViewPatterns #-}\n'+s.replace('import qualified Prelude as P',imports).replace('  ( ActionItem(..)','  ( Entity(..), Stamp(..), ActionItem(..)')
    for k,n,b in decs:
        assert n+'(..)' in s
        s=s.replace(' '+n+'(..)',' '+n+'('+n+')')
    return s+stamp+'\n'.join(ent(*d) for d in decs)
def events():
    s=(src/'Events.hs').read_text().replace('import Prelude','''import Prelude
import qualified Data.Int as I
import qualified Data.Primitive.PrimArray as A
import qualified Data.Primitive.SmallArray as S
import qualified Stepladder.Model.Types as M
'''+imports)
    types={n:parts(k,b) for k,n,b in decs}
    def replace(m):
        n=m[1];ts,i,order=types.pop(n)
        lines=m[2].splitlines()
        args=re.findall(r'^  (field_\w+) <- ',m[2],re.M)
        assert len(args)==len(ts) and lines[-1]=='  pure (Domain.'+' '.join([n]+args)+')',(n,lines)
        code=['decode'+n+'Fields = do','  r <- L.fresh%d (U.unsafeCoerce (Domain.Named Domain.Is%s))'%(i,n)]
        j=0
        for l in lines[:-1]:
            code.append(l)
            if ' <- ' not in l:
                assert l.strip()=='D.symbol "*"',l
                continue
            x=args[j];t=ts[j]
            qualified=re.sub(r'(?<![.\w])[A-Z]\w*(?![.\w])',lambda a:'Domain.'+a[0],t)
            value=slot(t,'('+x+' :: '+qualified+')')
            code.append('  Q.write%s r %d (%s)'%('Ref' if classify(t)=='h' else 'Word',1+order.index(j),value))
            j+=1
        code.append('  Q.seal r')
        return '\n'.join(code)
    s=re.sub(r'^decode(\w+)Fields = do\n((?:  [^\n]+\n?)+)',lambda m:replace(m)+'\n',s,flags=re.M)
    assert not types,len(types)
    return s
def model():
    s=(src/'Model.hs').read_text().replace('Entity(..)','Entity')
    s=s.replace('(Entity, Model,', '(Entity, Model, fromEntity, external,')
    s=s.replace('import qualified Data.ByteString as B','''import GHC.Exts (Any)
import Unsafe.Coerce (unsafeCoerce)
import qualified Stepladder.AP214 as Domain
import qualified Slots
import qualified Data.ByteString as B''')
    s=s[:s.index('data Entity where')]+'''-- A simple map value is the record itself, never (tag, record).
newtype Entity = Entity Any
data External = External !Domain.Stamp !(SmallArray (C.Component Parts.Tag))
external :: SmallArray (C.Component Parts.Tag) -> Entity
external xs = Entity (unsafeCoerce (External Domain.Complex xs))
simple :: a -> Entity
simple !value = Entity (unsafeCoerce value)

-- Typed publication boundary for alternative constructor-shaped readers.
fromEntity :: Domain.Entity a -> a -> Entity
fromEntity !_ !value = simple value

'''+s[s.index('type Model ='):]
    s=s.replace('Simple tag <$>','simple <$>').replace('  External collect','  external collect').replace('identity tag value -> collect entities identity (Simple tag value)','identity _ value -> collect entities identity (simple value)').replace('identity (External value)','identity (external value)')
    s=s[:s.index('    record identity entity =')]+'''    record identity (Entity raw) = E.symbol "#" <> E.integer64 identity <> E.symbol "=" <>
      (case Slots.stamp raw of
        Domain.Named tag -> Simple.encodeRecord tag (unsafeCoerce raw)
        Domain.Complex -> case unsafeCoerce raw of
          External _ value -> C.encode Parts.encode value) <> E.symbol ";"
'''
    return s
def fresh(v):
    ls=['''{-# LANGUAGE MagicHash, UnboxedTuples, GHCForeignImportPrim, UnliftedFFITypes, BangPatterns #-}
module Layout where
import GHC.Exts
import GHC.Ptr (Ptr(..))
import Slots (Open(..),Slot,ticket#)
import Control.Monad.STE.Internal (STE(..))
import Stepladder.Internal.EventDecoder (Decoder,effect)''']
    if v!='native':ls.append('import qualified Tables')
    cc=['#include "Cmm.h"']
    for i,(w,h) in enumerate(shapes):
        ty='S%d'%i
        ls.append('data '+ty+' = '+ty+' '+' '.join(['Any']+['Slot']*h+['{-# UNPACK #-} !Word']*w))
        ls.append('fresh%d :: Any -> Decoder s (Open s)'%i)
        head='fresh%d !tag = effect (STE (\\s0 -> '%i
        if v=='native':
            ls.append(head+'case ticket# tag s0 of { (# s1, t #) -> let !r = '+ty+' t'+' (unsafeCoerce# t)'*h+' (W# 0##)'*w+' in (# s1, Open (unsafeCoerce# r) #) }))')
            continue
        pre=head+'case Tables.shape%d of { Ptr it -> '%i
        if v=='cmm':
            name='sl_fresh_%d'%i
            ls.append('foreign import prim "'+name+'" alloc%d# :: Addr# -> Any -> State# s -> (# State# s, Any #)'%i)
            ls.append(pre+'case alloc%d# it tag s0 of { (# s1, r #) -> (# s1, Open r #) } }))'%i)
            cc.append(name+' (W_ table, P_ tag) {')
            cc.append('  P_ b; STK_CHK_GEN(); ALLOC_PRIM(WDS(%d)); b = Hp - WDS(%d); SET_HDR(b, table, CCCS);'%(h+w+2,h+w+1))
            for j in range(1,h+2):cc.append('  P_[b+WDS(%d)] = tag;'%j)
            for j in range(h+2,h+w+2):cc.append('  W_[b+WDS(%d)] = 0;'%j)
            cc.append('  return (b+1); }')
            continue
        steps=[]
        def go(expr,binder=None):
            j=len(steps)
            bind='s%d'%(j+1)
            if binder:bind='(# '+bind+', '+binder+' #)'
            if expr.startswith('anyToAddr#'):
                steps.append('case '+expr+' (unsafeCoerce# s%d) of { (# rw%d, %s #) -> case unsafeCoerce# rw%d of { s%d ->'%(j,j,binder,j,j+1))
            else:
                steps.append('case '+expr+' s%d of { '%j+bind+' ->')
        if v=='bytes':
            go('newByteArray# %d#'%((w+h)*8),'a')
            addr='(plusAddr# (mutableByteArrayContents# a) -16#)'
        else:
            go('newSmallArray# %d# tag'%(h+w),'a')
            go('anyToAddr# (unsafeCoerce# a :: Any)','b')
            addr='b'
        go('anyToAddr# tag','t')
        for j in range(1,h+2 if v=='bytes' else 2):go('writeAddrOffAddr# '+addr+' %d# t'%j)
        for j in range(h+2,h+w+2):go('writeWordOffAddr# '+addr+' %d# 0##'%j)
        go('writeAddrOffAddr# '+addr+' 0# it')
        ls.append(pre+'\n    '+'\n    '.join(steps)+'\n    case addrToAny# (plusAddr# '+addr+' 1#) of { (# r #) -> (# s%d, Open r #) }'%len(steps)+' }'*sum(x.count('{') for x in steps)+' }))')
    return '\n'.join(line.rstrip() for line in '\n'.join(ls).splitlines())+'\n','\n'.join(cc)+'\n'
def emit(v):
    dst=out/'Stepladder/AP214'; dst.mkdir(parents=True,exist_ok=True)
    (out/'Stepladder/AP214.hs').write_text(domainSource())
    incremental=out/'incremental/Stepladder/AP214'
    incremental.mkdir(parents=True,exist_ok=True)
    (incremental/'Events.hs').write_text(events())
    (dst/'Dispatch.hs').write_text(dispatch.replace(tags,'import Stepladder.AP214 (Entity(..))\n'))
    (dst/'Model.hs').write_text(model())
    for f in ['Decode.hs','Encode.hs','Components.hs','ComponentDecode.hs']:copyfile(src/f,dst/f)
    ls,cc=fresh(v)
    (out/'Layout.hs').write_text(ls)
    if v=='cmm':(out/'Alloc.cmm').write_text(cc)
# The variant is fixed by the branch. Reject stale parser-source adaptations.
[v]=[name for name in ('native','bytes','small','cmm') if (here.parent/name/'Probe.hs').is_file()]
out.mkdir(parents=True,exist_ok=False)
internal=out/'Stepladder/Internal/EventDecoder.hs'
internal.parent.mkdir(parents=True)
s=(here/'control/Stepladder/Internal/EventDecoder.hs').read_text()
marker='( Decoder, Suspension, DecodeError(..), run, resume'
assert s.count(marker)==1
s=s.replace(marker,marker+', effect, complete')
s += r"""
-- Constructor-at-end return; strict checks remain under the state lambda.
-- Like pure for defined value/input, with an explicitly saturated STE handoff.
complete :: a -> Decoder s a
complete value = Decoder $ \next _ input -> STE $ \state ->
  case value of
    !ready -> case input of
      !remaining -> unSTE (next ready remaining) state
"""
internal.write_text(s)
saturated=out/'saturated/Stepladder/AP214'
saturated.mkdir(parents=True)
events_source=(src/'Events.hs').read_text()
assert events_source.count('  pure (Domain.') == 915
events_source=events_source.replace('import Prelude', 'import qualified Stepladder.Internal.EventDecoder as Terminal\nimport Prelude')
(saturated/'Events.hs').write_text(events_source.replace('  pure (Domain.', '  Terminal.complete (Domain.'))
emit(v)

# Shared-handoff control: identical Native domain/layout/slots; only the four
# shared implementation modules and the schema lookup handoff differ.
shared=out/'shared'
for name in ['Internal/Label', 'Internal/DocumentStream', 'Model/Stream']:
    rel=Path('Stepladder')/(name+'.hs')
    dest=shared/rel
    dest.parent.mkdir(parents=True,exist_ok=True)
    copyfile(root/'src'/rel,dest)
dest=shared/'Stepladder/Internal/EventDecoder.hs'
current=(root/'src/Stepladder/Internal/EventDecoder.hs').read_text()
assert current.count(marker)==1
dest.write_text(current.replace(marker,marker+', effect, complete')+s[s.index('\n-- Constructor-at-end return;'):])
dest=shared/'Stepladder/AP214'
dest.mkdir(parents=True,exist_ok=True)
lookup=(out/'Stepladder/AP214/Dispatch.hs').read_text()
lookup=lookup.replace('withEntity, entityName', 'withEntity, withEntitySTE, entityName')
lookup=lookup.replace('import qualified Data.ByteString as B', 'import Control.Monad.STE.Internal (STE(..), unSTE)\nimport qualified Data.ByteString as B')
lookup += r'''
-- Same table and selected tag; the state token reaches the selected callback
-- in this function, rather than returning an underapplied STE action.
withEntitySTE :: B.ByteString -> STE S.DecodeError s r
              -> (forall a. Entity a -> STE S.DecodeError s r) -> STE S.DecodeError s r
withEntitySTE name missing found = STE $ \state -> case Map.lookup name entities of
  Nothing -> unSTE missing state
  Just (SomeEntity tag) -> unSTE (found tag) state
'''
(dest/'Dispatch.hs').write_text(lookup)
model_source=model()
assert model_source.count('Stream.foldExchangeWithRecords Simple.withEntity ')==1
(dest/'Model.hs').write_text(model_source.replace('Stream.foldExchangeWithRecords Simple.withEntity ', 'Stream.foldExchangeWithRecords Simple.withEntitySTE '))

# A static string-dependency slice, not a runtime policy threaded through Decoder.
# Only string-dependent schema functions take Pool s; all other signatures and
# definitions remain byte-for-byte the saturated control.
import json
pooled = out/'pooled/Stepladder/AP214'
pooled.mkdir(parents=True)
base_events = (saturated/'Events.hs').read_text()
pattern = re.compile(r'^(decode\w+) :: ([^\n]+)\n\1 = (.*?)(?=\n(?=decode\w+ ::)|\Z)', re.M|re.S)
blocks = {m[1]:m[3] for m in pattern.finditer(base_events)}
assert len(blocks) == len(re.findall(r'^decode\w+ ::', base_events, re.M))
refs = lambda body: set(re.findall(r'(?<![.\w])decode\w+\b', body))
needs = {name for name,body in blocks.items() if re.search(r'\bD\.text(?:Value)?\b',body)}
while True:
    closure = needs | {name for name,body in blocks.items() if refs(body) & needs}
    if closure == needs: break
    needs = closure
assert 'decodeLabel' in needs and 'decodeCartesianPoint' in needs
assert 'decodeLengthMeasure' not in needs
assert all(refs(body) <= blocks.keys() for body in blocks.values())
def thread(body, prefix=''):
    if prefix:
        body = re.sub(r'\b'+re.escape(prefix)+r'(decode\w+)\b',
                      lambda m: '('+prefix+m[1]+' pool)' if m[1] in needs else m[0], body)
    else:
        body = re.sub(r'(?<![.\w])(decode\w+)\b',
                      lambda m: '('+m[1]+' pool)' if m[1] in needs else m[0], body)
    return re.sub(r'\bD\.text(Value)?\b',
                  lambda m: '(Terminal.pooledText'+('Value' if m[1] else '')+' pool)',body)
def pool_event(m):
    if m[1] not in needs: return m[0]
    return m[1]+' :: Pool.Pool s -> '+m[2]+'\n'+m[1]+' pool = '+thread(m[3])
pooled_events = pattern.sub(pool_event, base_events)
pooled_events = pooled_events.replace('import Prelude', 'import qualified Stepladder.Internal.StringPool as Pool\nimport Prelude')
(pooled/'Events.hs').write_text(pooled_events)
lookup = (dest/'Dispatch.hs').read_text()
lookup = lookup.replace('import qualified Data.ByteString as B', 'import qualified Stepladder.Internal.StringPool as Pool\nimport qualified Data.ByteString as B')
lookup = lookup.replace('eventDecoder :: Entity a ->', 'eventDecoder :: Pool.Pool s -> Entity a ->')
lookup = re.sub(r'^eventDecoder (Is\w+) = Stream\.(decode\w+)$',
                lambda m: 'eventDecoder '+('pool' if m[2] in needs else '_')+' '+m[1]+' = Stream.'+m[2]+(' pool' if m[2] in needs else ''), lookup, flags=re.M)
(pooled/'Dispatch.hs').write_text(lookup)
components = (out/'Stepladder/AP214/Components.hs').read_text()
components = components.replace('import Prelude', 'import qualified Stepladder.Internal.StringPool as Pool\nimport qualified Stepladder.Internal.EventDecoder as Terminal\nimport Prelude')
components = components.replace('decode :: Tag a ->', 'decode :: Pool.Pool s -> Tag a ->')
pattern_component = re.compile(r'^decode (Is\w+) = (.*?)(?=\ndecode Is|\n\w+ ::|\Z)', re.M|re.S)
def pool_component(m):
    changed = thread(m[2], 'Read.')
    return 'decode '+('pool' if changed != m[2] else '_')+' '+m[1]+' = '+changed
components = pattern_component.sub(pool_component,components)
(pooled/'Components.hs').write_text(components)
model_source = (dest/'Model.hs').read_text()
model_source = model_source.replace('import GHC.Exts (Any)', 'import Control.Monad.STE (handleSTE)\nimport qualified Stepladder.Internal.StringPool as Pool\nimport GHC.Exts (Any)')
old = r"""readChunks chunks = finish $ Stream.foldExchangeWithRecords Simple.withEntitySTE Simple.eventDecoder
  (C.decode Parts.withComponent Parts.decode)
  (\entities identity _ value -> collect entities identity (simple value))
  (\entities identity value -> collect entities identity (external value)) emptyBatch chunks"""
new = r"""-- Only these constructor-only sinks see reserved Texts. Neither inspects
-- payload bytes. Seal before leaving this private STE scope and publishing.
readChunks chunks = finish $ handleSTE id $ do
  pool <- Pool.new
  result <- Stream.foldExchangeWithRecordsIn Simple.withEntitySTE (Simple.eventDecoder pool)
    (C.decode Parts.withComponent (Parts.decode pool))
    (\entities identity _ value -> collect entities identity (simple value))
    (\entities identity value -> collect entities identity (external value)) emptyBatch chunks
  Pool.finish pool
  pure result"""
assert old in model_source
(pooled/'Model.hs').write_text(model_source.replace(old,new))
(out/'string-dependencies.json').write_text(json.dumps(dict(
    author='Carter Schonwald', total=len(blocks), string_dependent=sorted(needs),
    unchanged=sorted(blocks.keys()-needs)),indent=2)+'\n')

from generate_wip import emit_wip
emit_wip(stock, out)
