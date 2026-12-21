"""Check uncompressed IBS captures, including perf's metadata-only dummy event."""
from collections import Counter
from pathlib import Path
import argparse
import json
import struct


def inspect(path, expected_cpu=2):
    phase_output = path.with_suffix(".out")
    pairs = dict(line.split("=", 1) for line in phase_output.read_text().splitlines() if "=" in line)
    start, stop = int(pairs["load_start_ns"]), int(pairs["load_stop_ns"])
    assert start < stop and pairs["entities"] == "3645173"
    with path.open("rb") as f:
        head = f.read(104)
        assert head[:8] == b"PERFILE2"
        attr_size, attrs, attrs_size, data, data_size = struct.unpack_from("<QQQQQ", head, 16)
        assert attrs_size % attr_size == 0
        ibs = []
        for offset in range(attrs, attrs + attrs_size, attr_size):
            f.seek(offset)
            attr = f.read(attr_size - 16)
            ids_offset, ids_size = struct.unpack("<QQ", f.read(16))
            pmu, size, config, period, sample_type = struct.unpack_from("<IIQQQ", attr)
            if pmu in (12, 13):
                flags = struct.unpack_from("<Q", attr, 40)[0]
                assert not flags & (1 << 10), "fixed-period mode, not frequency adaptation"
                assert not flags & ((1 << 4) | (1 << 5)), "keep user and kernel samples"
                assert struct.unpack_from("<i", attr, 92)[0] == 1, "CLOCK_MONOTONIC"
                f.seek(ids_offset)
                ids = set(struct.unpack("<" + "Q" * (ids_size // 8), f.read(ids_size)))
                ibs.append((pmu, config, period, sample_type, ids))
            else:
                assert (pmu, config) == (1, 9), "only the metadata dummy may accompany IBS"
        assert len(ibs) == 1
        pmu, config, period, sample_type, ids = ibs[0]
        allowed = sum(1 << bit for bit in (0, 1, 2, 6, 7, 8, 9, 10, 16))
        assert not sample_type & ~allowed, hex(sample_type)
        assert sample_type & (1 << 10) and sample_type & (1 << 8)
        types, cpus, intervals, low_bits, ips, accepted_ips, modes = [Counter() for _ in range(7)]
        invalid = inexact = samples = outside = accepted = 0
        first = last = None
        f.seek(data)
        while f.tell() < data + data_size:
            h = f.read(8)
            kind, misc, length = struct.unpack("<IHH", h)
            assert length >= 8
            body = f.read(length - 8)
            assert len(body) == length - 8
            types[kind] += 1
            if kind != 9:
                continue
            at = 0
            def word():
                nonlocal at
                value = struct.unpack_from("<Q", body, at)[0]
                at += 8
                return value
            if sample_type & (1 << 16): assert word() in ids
            ip = word() if sample_type & 1 else None
            if sample_type & 2: word()
            timestamp = word() if sample_type & 4 else None
            if sample_type & (1 << 6): word()
            if sample_type & (1 << 9): word()
            cpu = word() & 0xffffffff if sample_type & (1 << 7) else None
            represented = word() if sample_type & (1 << 8) else None
            raw_size = struct.unpack_from("<I", body, at)[0]
            at += 4
            raw = body[at:at + raw_size]
            assert len(raw) == raw_size and raw_size >= 20
            caps = struct.unpack_from("<I", raw)[0]
            ctl = struct.unpack_from("<Q", raw, 4)[0]
            bad_rip = False
            if pmu == 13:
                assert config & (1 << 19) and ctl & (1 << 19)
                assert caps & (1 << 3), "Op reload randomization capability"
                low_bits[(ctl >> 32) & 127] += 1
                op_data = struct.unpack_from("<Q", raw, 20)[0]
                bad_rip = bool(op_data & (1 << 38))
                invalid += bad_rip
            else:
                assert config & (1 << 57) and ctl & (1 << 57), "Fetch randomization disabled"
            inexact += not bool(misc & 0x4000)
            samples += 1
            cpus[cpu] += 1
            intervals[represented] += 1
            ips[hex(ip)] += 1
            outside += not start <= timestamp <= stop
            if not bad_rip and misc & 0x4000 and start <= timestamp <= stop:
                accepted += 1
                accepted_ips[hex(ip)] += 1
                modes[misc & 7] += 1
            first = timestamp if first is None else min(first, timestamp)
            last = timestamp if last is None else max(last, timestamp)
        assert f.tell() == data + data_size
        bad = {kind: types[kind] for kind in (2, 5, 6, 13) if types[kind]}
        assert not bad, ("lost/throttled records", bad)
        assert samples and set(cpus) == {expected_cpu}
        if pmu == 13:
            assert len(low_bits) > 1, "no observed counter-bit variation"
        return dict(pmu=pmu, config=hex(config), requested_period=period,
                    sample_type=hex(sample_type), samples=samples, inexact=inexact,
                    invalid_op_rip=invalid, cpu_samples=dict(cpus), periods=dict(intervals),
                    op_counter_low7=dict(sorted(low_bits.items())), record_counts=dict(types),
                    first_ns=first, last_ns=last, top_ips=ips.most_common(40),
                    load_start_ns=start, load_stop_ns=stop, outside_phase=outside,
                    accepted_samples=accepted, accepted_cpu_modes=dict(modes),
                    accepted_ip_counts=dict(accepted_ips))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("capture", type=Path)
    parser.add_argument("new_output", type=Path)
    args = parser.parse_args()
    result = inspect(args.capture)
    with args.new_output.open("x") as f:
        json.dump(result, f, indent=2)
        f.write("\n")
    print({k: v for k, v in result.items() if k not in ("op_counter_low7", "top_ips", "accepted_ip_counts")})
