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

## What is proved

The claims are the `requires` and `ensures` in [`topk/src/lib.rt`](topk/src/lib.rt), and the definitions they use are in [`topk/specs/Lib.antt`](topk/specs/Lib.antt). Nothing else has to be read to know what the crate promises.

| Function | Result |
|---|---|
| `top_k(scores, k)` | The indices of the top k scores, as `TopK` defines it |
| `dot_i8(a, b)` | The exact inner product as an `i64`, for equal lengths below 2^49 |
| `search(query, vectors, k)` | The numbers of the k vectors with the largest inner products. The vectors are stored one after the other, each as long as the query. |

`TopK` says that the list has min(k, n) entries, each is an item's index, none appears twice, they are in order, and each one kept comes before each item left out. `topk/proofs/Unique.antt` proves that only one list fits that.

The whole crate is `#![total]`: every function ends and never panics. As in all of Rattle, running out of stack or heap still aborts.

`top_k` compares each score with up to k kept ones, so it takes about n * k steps.

## Checks

```sh
bazel test //topk:topk_test   # runs the compiled code on a few inputs
checks/mutants.sh             # breaks the code in 13 ways, and checks that the build refuses each
```

`topk/proofs/Examples.antt` pins what `TopK` accepts and refuses on small lists.
