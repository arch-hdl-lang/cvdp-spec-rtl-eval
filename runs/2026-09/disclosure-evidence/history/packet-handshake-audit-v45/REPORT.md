# Packet controller transmit audit

B v32 round 1 passed initially; C v32 round 1 passed after two repairs. A v40 rounds 1 and 2 both exhausted four repairs.

## Round 2
Actual ADD response received by the harness: AB AB 00 30 58; expected AB CD 00 30 58. The first byte is duplicated; header endianness is not reversed.

In S_SEND_FIRST_BYTE, the seq block sets sent_first on tx_done_tick_i, while the transition tests the old sent_first value. This inserts an additional state-transition edge. The registered tx_data update in S_RESPONSE_READY then arrives too late for the harness's next-byte sampling. Changing only `-> S_RESPONSE_READY when sent_first;` to `-> S_RESPONSE_READY when tx_done_tick_i;` passes all five seeds and all ten tests, without changing reset, port latency, byte ordering, arithmetic or checksum.

All four repairs alternated the header order AB/CD and CD/AB, never removing the delayed transition. The harness messages print Expected CD got AB without the byte index or captured sequence, encouraging the wrong interpretation, though the full source and spec allow the right diagnosis.

C's passing FSM transitions directly on tx_done_tick_i and selects the response byte combinationally from its index.

## Round 1
Different transmit bug: S_RESPONSE_READY waits for another tx_done before presenting the next byte and pulses tx_start only inside that condition. The next byte should already be available for transmission; completion should advance the byte index. Final candidate additionally has reversed header order from its repairs.

Isolated correction restores AB/CD and continuously presents the indexed response byte while transmitting, advancing the index only on tx_done. All five seeds pass all ten tests. Kept the original reset and arithmetic to isolate this cause.

## Scope
Diagnostic harness differs only by printing the captured byte sequence before existing assertions; no stimulus or checks changed. Original diagnostic copies fail, corrected copies pass. Official frozen run scores and candidates unchanged; no model calls or shared learn-store writes.

Recommendation: future feedback should include response byte index and complete expected/actual byte vectors to distinguish ordering errors from duplicated/skipped bytes. No shared prompt or harness change applied here.
