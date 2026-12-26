# rattle-topk

An exact top-k search over `i8` vectors, written and proved in [Rattle](https://github.com/anthropics/rattle).

**The larger score is nearer:** an item with a larger inner product comes first, and between equal scores the lower index comes first.

## Build and proof check

The folder is a Bazel module of its own. It expects a checkout of `anthropics/rattle` at `../rattle` whose compiler is already bootstrapped (`../rattle/rattle/build/rattle`).

```sh
bazel build //topk
```

This proves every contract in `topk/src` and fails if a goal is open, so exit status 0 is the verdict. The first run also checks Rattle's logic and standard library, which took 3 minutes on 20 threads. Later runs take seconds.

While editing, `bazel run //topk:topk.dev` lists open goals. It gives no verdict.

Tested with Rattle at commit 3237c1496 and Bazel 9.3.1, on x86-64 Linux.
