"""Cycle-level Python model of the specified controller/RAM schedule.
This is NOT an HDL simulator. It checks address sequence, accumulator, decisions,
RD ordering and cycle bounds against the C Fixed golden and direct-window oracle.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]/'test_vectors'


def words(folder, name):
    return [int(s, 16) for s in (folder/(name+'.hex')).read_text().splitlines()]


def check(folder):
    ace = words(folder, 'aceMap2D')
    mask = words(folder, 'd_mask')
    alpha, = words(folder, 'alpha')
    expected = words(folder, 'detect_map')
    sums = words(folder, 'sum_train_map')
    valid = words(folder, 'cut_valid_map')
    index, r, d, sample_idx, total = 0, 0, 0, 0, 0
    rd_valid, rd_data = False, 0
    state = 'CHECK'
    cycles = reads = hits = emitted = 0
    while state != 'IDLE':
        cycles += 1
        assert cycles < 500000
        assert index == r + 288*d and 0 <= index < 23040
        active = bool(mask[d] and 17 <= r < 271)
        next_rd_valid = False
        if state == 'CHECK':
            sample_idx = 0
            if active:
                if r == 17:
                    total = 0
                state = 'REQUEST'
            else:
                state = 'OUTPUT'
        elif state == 'REQUEST':
            if r == 17:
                addr = (index-17+sample_idx if sample_idx < 16 else
                        index+2+sample_idx-16 if sample_idx < 32 else index)
            else:
                addr = index + [-18, 1, -2, 17, 0][sample_idx]
            assert d*288 <= addr < (d+1)*288
            rd_data = ace[addr]
            next_rd_valid = True
            reads += 1
            state = 'WAIT'
        elif state == 'WAIT':
            assert rd_valid
            if sample_idx == (32 if r == 17 else 4):
                state = 'OUTPUT'
            else:
                if r != 17 and sample_idx < 2:
                    total -= rd_data
                else:
                    total += rd_data
                assert 0 <= total <= 512
                sample_idx += 1
                state = 'REQUEST'
        elif state == 'OUTPUT':
            assert int(active) == valid[index]
            if active:
                assert rd_data == ace[index]
                direct = sum(ace[index-j]+ace[index+j] for j in range(2,18))
                assert direct == total == sums[index]
            hit = int(active and (rd_data << 10) > alpha*total)
            assert hit == expected[index], (folder.name,index)
            emitted += 1
            hits += hit
            if index == 23039:
                state = 'IDLE'
            else:
                index += 1
                if r == 287:
                    r = 0
                    d += 1
                else:
                    r += 1
                state = 'CHECK'
        rd_valid = next_rd_valid
    assert emitted == 23040
    print(f'PASS schedule {folder.name}: cells={emitted}, reads={reads}, '
          f'clocks={cycles}, hits={hits}')


for folder in (ROOT/'masked', ROOT/'edges'):
    check(folder)
