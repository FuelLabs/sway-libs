# Reentrancy Guard Library

The Reentrancy Guard Library provides an API to check for and disallow reentrancy on a contract. A reentrancy attack happens when a function is externally invoked during its execution, allowing it to be run multiple times in a single transaction.

The reentrancy check is used to check if a contract ID has been called more than once in the current call stack.

A reentrancy, or "recursive call" attack can cause some functions to behave in unexpected ways. This can be prevented by asserting a contract has not yet been called in the current transaction. An example can be found [here](https://swcregistry.io/docs/SWC-107).

For implementation details on the Reentrancy Guard Library please see the [Sway Libs Docs](https://fuellabs.github.io/sway-libs/master/sway_libs/reentrancy/reentrancy/).

## Importing the Reentrancy Guard Library

In order to use the Reentrancy Guard library, the Reentrancy Guard Library must be added to your `Forc.toml` file and then imported into your Sway project.

To add the Reentrancy Guard Library as a dependency to your `Forc.toml` file in your project, add the following lines to its `[dependencies]` section.

```toml
[dependencies]
reentrancy = { git = "https://github.com/FuelLabs/sway-libs", tag = "v0.28.0" }
```

> **NOTE:** Be sure to set the tag to the latest release.

To import the Reentrancy Guard Library to your Sway Smart Contract, add the following to your Sway file:

```sway
use reentrancy::*;
```

## Basic Functionality

Once imported, using the Reentrancy Library can be done by calling one of the two functions:

- `is_reentrant() -> bool`
- `reentrancy_guard()`

### Using the Reentrancy Guard

Once imported, using the Reentrancy Guard Library can be used by calling the `reentrancy_guard()` in your Sway Smart Contract. The following shows a Sway Smart Contract that applies the Reentrancy Guard Library:

```sway
use reentrancy::reentrancy_guard;

abi MyContract {
    fn my_non_reentrant_function();
}

impl MyContract for Contract {
    fn my_non_reentrant_function() {
        reentrancy_guard();

        // my code here
    }
}
```

### Checking Reentrancy Status

To check if the current caller is a reentrant, you may call the `is_reentrant()` function.

```sway
use reentrancy::is_reentrant;

fn check_if_reentrant() {
    assert(!is_reentrant());
}
```

## Native-asset transfers and cross-contract calls

A native-asset transfer does not invoke code on the receiver, so the transfer alone cannot trigger callback-style reentrancy. This is different from an explicit contract call: an external call transfers control to another contract, which may call the original contract again directly or through additional contracts, proxies, or fallback paths.

Apply checks-effects-interactions and use `reentrancy_guard()` on entry points where such a recursive or cyclic call path could violate an invariant. The guard detects whether the current contract ID already appears in the active call stack, so it catches reentry into this contract through any intermediate contract chain. Reentrancy that targets a *different* vulnerable contract is out of its scope — checks-effects-interactions still applies — and the guard does not replace validation of the complete call topology.

Treat storage loaded before an external call as potentially stale afterward. Reload it, or prove that no reachable callback can mutate it; the guard alone does not make a cached snapshot safe.
