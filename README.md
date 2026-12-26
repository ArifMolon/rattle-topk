# rattle-topk

An exact top-k search over `i8` vectors, written and proved in [Rattle](https://github.com/anthropics/rattle).

**The larger score is nearer:** an item with a larger inner product comes first, and between equal scores the lower index comes first.

## Build and proof check

The folder is a Bazel module of its own. It expects a checkout of `anthropics/rattle` at `../rattle` whose compiler is already bootstrapped (`../rattle/rattle/build/rattle`).

```sh
bazel build //topk
bazel test //topk:topk_test
```

The check is both commands, each with exit status 0:

- The build checks the proofs of every contract in `topk/src`, and fails if a goal is open. That alone is no verdict: `topk` is a library, and Rattle's [threat model](https://github.com/anthropics/rattle/blob/main/rattle/docs/THREAT_MODEL.md) ("Unlinked libraries") says that a library that builds can still have a false contract.
- The test carries the verdict. It links the library into a program that calls all three functions, verifies that whole program, and then runs it on a few inputs.

The first build also checks Rattle's logic and standard library, which took 3 minutes on 20 threads. Later runs take seconds.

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

`top_k` compares each score with up to k kept ones, so it takes about n * k steps. Its speed was not measured, and there is no SIMD version.

## Checks

```sh
checks/mutants.sh   # breaks the code in 13 ways, and checks that the build refuses each
```

A refusal means "not proved by the proofs in the repo", not "proved wrong". A correct body can be refused too, when a handwritten proof no longer fits it.

`topk/proofs/Examples.antt` pins what `TopK` accepts and refuses on small lists. It also shows what is wrong with two of the 13: `search-same` gives an answer that `TopK` refuses, and `search-late`, when there is at least one vector, reads past the end of the vectors.

## License

Apache-2.0, the same as Rattle. See [LICENSE](LICENSE).
