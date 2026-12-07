// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Assertion} from "./Assertion.sol";
import {RuntimePhEvm} from "./RuntimePhEvm.sol";

/// @notice Experimental base for externally triggered workload policies.
/// @dev The standalone runtime invokes check() once per proposal. Existing PhEvm
/// fork/transaction cheatcodes are not available in that runner. No side effects
/// execute during evaluation; successful evaluations authorise an exact call.
abstract contract RuntimeAssertion is Assertion {
    RuntimePhEvm internal constant runtime =
        RuntimePhEvm(address(uint160(uint256(keccak256("CredibleRuntimePhEvm.v1")))));

    /// @notice Runtime proposals use check(), not chain transaction triggers.
    function triggers() external pure override {}

    /// @notice Revert to reject the proposal. Returning normally approves it.
    function check() external view virtual;
}
