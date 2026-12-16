// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {Credible} from "../src/Credible.sol";
import {NO_EXPIRY, PhEvm} from "../src/PhEvm.sol";

contract RiskSignalTest is Test, Credible {
    bytes32 constant FLAGS = keccak256("address-flags");

    function testRiskSignalSelector() public pure {
        assertEq(PhEvm.riskSignal.selector, bytes4(0x0fb6f698));
    }

    // Example policy: require a recent sync and reject only active, nonzero flags.
    function allowsDeposit(address account) internal view returns (bool) {
        PhEvm.RiskSignal memory s = ph.riskSignal(FLAGS, bytes32(uint256(uint160(account))));
        require(s.syncedAt != 0 && block.timestamp <= uint256(s.syncedAt) + 60, "risk feed unavailable");
        bool active = s.validUntil == NO_EXPIRY || block.timestamp < s.validUntil;
        return !s.found || !active || s.value == 0;
    }

    function testAddressFlagExpiresAtItsDeadline() public {
        address account = address(0x1234);
        bytes memory callData = abi.encodeCall(PhEvm.riskSignal, (FLAGS, bytes32(uint256(0x1234))));
        vm.mockCall(address(ph), callData, abi.encode(true, 1, 42, 90, 120, 100));
        vm.warp(119);
        assertFalse(allowsDeposit(account));
        vm.warp(120);
        assertTrue(allowsDeposit(account));
    }
}
