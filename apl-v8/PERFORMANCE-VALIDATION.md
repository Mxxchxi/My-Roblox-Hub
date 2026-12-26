# Performance validation

Status NOT MEASURED. Use an authorized test environment and the same machine, game build, graphics/FPS settings, account, resolution and network for V7.9.83 and V8. Keep production sync off and use separate settings. Record the commit and bridge availability. If either version cannot run under the authorized interface, record BLOCKED and do not compare unmatched workloads.

1. Run one account first, then repeat with the same number of accounts (up to 15 if the machine supports it). Close other workloads and record idle baseline. Alternate version order for at least three runs per condition.
2. Record startup from launch to UI ready, then sample process CPU and private bytes/working set every 5 seconds using Windows Performance Monitor. Identify the same Roblox processes each run. Report CPU normalized to total logical processors, process totals and sampling duration. Record the idle and active windows separately.
3. Capture frame time using the game or Roblox supported performance statistics/profiler. Report median and p95 milliseconds. Measure 30–60 minutes including at least two 15-minute scans. Record private-byte change over time and post-stop memory after a settling period.
4. For scheduler overhead use development instrumentation around scheduler:step with os.clock in an authorized build, record calls and elapsed time, and remove instrumentation for normal runs. Report timing overhead and whether instrumentation was enabled. Count active frame connections before and after repeated start/stop and pause/resume cycles.
5. Compare like-for-like runs. Report raw values and variation, failures and bridge limitations. Do not infer CPU or RAM from source size. No runtime or multi-account performance measurement was performed in Phase 6.1.
