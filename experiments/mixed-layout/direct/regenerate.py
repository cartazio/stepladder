"""Regenerate the branch loader and tests, or check the committed snapshots."""
from pathlib import Path
import argparse
import subprocess
import sys
import tempfile

here = Path(__file__).resolve().parent
root = here.parents[2]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--check", action="store_true")
args = parser.parse_args()
# The three alternative source roots differ only at Events. A stale file from the
# pre-control layout would take precedence over all Cabal alternatives.
event = Path("Stepladder/AP214/Events.hs")
if (here / "generated" / event).exists():
    sys.exit("stale shared Events.hs would shadow the construction control")
with tempfile.TemporaryDirectory() as tmp:
    out = Path(tmp)
    subprocess.run([sys.executable, here / "generate.py", here / "input",
                    out / "generated"], check=True)
    driver = (root / "app-ap203-measure/Main.hs").read_text()
    for marker, replacement in [
        ("load ::", 'foreign import ccall unsafe "gate" gate :: Int -> IO ()\n\nload ::'),
        ("  start <- getMonotonicTimeNSec", "  gate 1\n  start <- getMonotonicTimeNSec"),
        ("  stop <- getMonotonicTimeNSec", "  stop <- getMonotonicTimeNSec\n  gate 0"),
        ("  completed <- getRTSStats", '  completed <- getRTSStats\n  putStrLn (name ++ "_start_ns=" ++ show start)\n  putStrLn (name ++ "_stop_ns=" ++ show stop)'),
    ]:
        assert driver.count(marker) == (2 if "getMonotonic" in marker else 1), marker
        driver = driver.replace(marker, replacement)
    driver = driver.replace('import Control.Exception (evaluate)', '''import Control.Exception (evaluate)
#ifdef MMAP_INPUT
import qualified MappedFile
#endif''')
    driver = driver.replace('  bytes <- B.readFile path', '''#ifdef MMAP_INPUT
  bytes <- MappedFile.readFile path
#else
  bytes <- B.readFile path
#endif''')
    (out / "Timed.hs").write_text(driver)
    indexed_driver = driver.replace('import qualified Stepladder.AP214.Model as Model',
                                    'import qualified Stepladder.AP214.IndexedModel as Model')
    indexed_driver = indexed_driver.replace('Model.readChunks [bytes]', 'Model.readBytes bytes')
    indexed_driver = indexed_driver.replace('inputStrategy = "file-read"', 'inputStrategy = "mmap"')
    indexed_driver = indexed_driver.replace('decoderStrategy = "evented-typed-"',
                                            'decoderStrategy = "structural-recursive-typed-"')
    (out / "IndexedTimed.hs").write_text(indexed_driver)
    (out / "tests").mkdir()
    for name, inputs in [("Laws", [root / "test-ap203/Main.hs"]), ("Stress", [])]:
        data = subprocess.check_output([sys.executable, here / (name.lower() + ".py"), *inputs])
        (out / "tests" / (name + ".hs")).write_bytes(data)
    for src in sorted(out.rglob("*")):
        if src.is_file():
            dest = here / src.relative_to(out)
            if not dest.exists() or dest.read_bytes() != src.read_bytes():
                if args.check:
                    sys.exit("stale generated file: " + str(dest))
                dest.parent.mkdir(parents=True, exist_ok=True)
                dest.write_bytes(src.read_bytes())
