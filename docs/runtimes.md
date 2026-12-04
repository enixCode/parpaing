# Engines

Each sandbox runs with an engine (an OCI runtime), chosen with `runtime` or `PARPAING_RUNTIME`. parpaing must work with the three below.

| Engine | What it is |
|---|---|
| runc | Docker's default: the sandbox shares the host's kernel |
| runsc (gVisor) | A kernel written in Go between the sandbox and the host |
| Kata Containers | A small virtual machine per sandbox |

## What works where

✅ tested. ❓ not tested yet. ❌ does not work. runc and runsc: the API tests run on both in CI.

| Feature | runc | runsc | Kata | To check |
|---|---|---|---|---|
| Create, list, read, remove | ✅ | ✅ | ❓ | |
| Labels | ✅ | ✅ | ❓ | Docker labels on the container, outside the engine: expected the same everywhere |
| Any image | ✅ | ✅ | ❓ | Docker pulls the image before the engine starts: expected the same everywhere |
| Run a command | ✅ | ✅ | ❓ | |
| Hardening (9 capabilities) | ✅ | ✅ | ❓ | runsc: the same 9 capabilities (`0x200004fb`), apt and ping work |
| Daemon as main process | ✅ | ✅ | ❓ | parpaingd from a read-only volume: any image starts, processes left behind are collected, signals from inside do not end it |
| Memory and CPU limits | ✅ | ✅ | ❓ | runsc: free shows the memory limit; past its memory, the whole sandbox stops (Docker starts it again), not one process. Kata: the limits apply inside the virtual machine, which costs ~150 to 300 MB more |
| Process limit | ✅ | ✅ | ❓ | The machine stays responsive (tested on a 2 GB VM). runsc: the limit counts gVisor's own threads; one process stops at about 4,000 threads, a fork bomb stops the whole sandbox. The memory cap is what protects the machine: without it, the VM froze |
| Back after a restart | ✅ | ❌ | ❓ | Docker restarts the sandbox on every engine. runsc: it comes back empty, every file written is lost; save the work with an archive first |
| Network isolation, egress proxy | ✅ | ✅ | ❓ | One internal network per sandbox, the egress proxy as the only way out: nothing depends on the engine |
| Local network (`PARPAING_ALLOW_LOCAL`) | ✅ | ❓ | ❓ | The rules live in the egress proxy, which always runs on runc: expected the same everywhere |
| Stop a command | ❓ | ❓ | ❓ | Stops the command and everything it started |
| Archives | ✅ | ✅ | ❓ | The sandbox's own `tar` runs through exec |
| Stop and start | ❓ | ❓ | ❓ | |
| Live resize | ❓ | ❓ | ❓ | Kata: memory and CPU added to a running virtual machine |
| Sandbox daemon, sessions, File API, terminal | ❓ | ❓ | ❓ | Runs inside the sandbox: expected the same everywhere |
| Preview URLs | ❓ | ❓ | ❓ | |
| Shared memory (`shm`) | ✅ | ❓ | ❓ | Docker's `ShmSize`. runsc: gVisor may give its own `/dev/shm`; check that `df /dev/shm` shows the size. Kata: to check |
| Variables (`env`) | ✅ | ❓ | ❓ | The container's environment, given to the engine in the OCI spec: expected the same everywhere |
| Disk limit | ❌ | ✅ | ❓ | runc and Kata need host setup (xfs quotas): without it, Docker ignores the size, so parpaing only records it. runsc: parpaing sets gVisor's overlay size per sandbox by annotation; writes stop at exactly the size |
| Snapshots | ❓ | ❓ | ❓ | runsc: does `docker commit` see files written inside gVisor? |
| GPU | ❓ | ❓ | ❓ | |
