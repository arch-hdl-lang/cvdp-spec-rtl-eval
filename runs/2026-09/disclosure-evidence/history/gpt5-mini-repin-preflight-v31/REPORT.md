# v31 preflight results

Completed all nine trajectories using GPT-5 mini high reasoning. All final candidates passed all five simulator seeds. Elapsed batch time: 8 minutes 8 seconds. Estimated API cost: $0.385.

| Lane | Initial pass | Final pass | Repairs |
|---|---:|---:|---:|
| A: ARCH + MCP + learning | 0/3 | 3/3 | 3 |
| B: SystemVerilog | 1/3 | 3/3 | 5 |
| C: ARCH without retrieval | 2/3 | 3/3 | 1 |

A needed one repair on each problem. B needed three repairs on convolutional encoder (including an initial missing output file), two on data-bus controller, and none on DBI. C needed one repair on data-bus controller and none on the other two.

Post-run input pin verification passed. All three lanes report the global learning store unchanged. All bridge configurations used text-blocks-v1. Stream audit found 0 API error/turn-failed events; A recorded 27 MCP calls.

This small run validates operation of the frozen setup; it does not establish a reliable lane advantage. The full run has not been launched.
