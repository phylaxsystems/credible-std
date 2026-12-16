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

    function testSyncTimeIsIndependentOfAMissingRow() public {
        assertEq(PhEvm.riskSignalSyncedAt.selector, bytes4(0x90d0090e));
        bytes memory sync = abi.encodeCall(PhEvm.riskSignalSyncedAt, ());
        vm.mockCall(address(ph), sync, abi.encode(0));
        assertEq(ph.riskSignalSyncedAt(), 0);

        uint64 timestamp = uint64(type(uint32).max) + 2;
        vm.mockCall(address(ph), sync, abi.encode(timestamp));
        vm.mockCall(address(ph), abi.encodeCall(PhEvm.riskSignal, (FLAGS, bytes32(0))), abi.encode(0, 0, 0));
        assertEq(ph.riskSignal(FLAGS, bytes32(0)).updatedAt, 0);
        assertEq(ph.riskSignalSyncedAt(), timestamp);
    }

    function testRiskSignalDecodesFullWidthValueAndTimestamps() public {
        bytes32 subject = bytes32(uint256(0x1234));
        bytes memory callData = abi.encodeCall(PhEvm.riskSignal, (FLAGS, subject));
        vm.mockCall(address(ph), callData, abi.encode(type(uint256).max, 90, 120));

        PhEvm.RiskSignal memory signal = ph.riskSignal(FLAGS, subject);
        assertEq(signal.value, type(uint256).max);
        assertEq(signal.updatedAt, 90);
        assertEq(signal.validUntil, 120);
    }

    // Example policy: require an explicit, unexpired zero flag.
    function allowsDeposit(address account) internal view returns (bool) {
        PhEvm.RiskSignal memory s = ph.riskSignal(FLAGS, bytes32(uint256(uint160(account))));
        bool active = s.validUntil == NO_EXPIRY || block.timestamp < s.validUntil;
        return s.updatedAt != 0 && active && s.value == 0;
    }

    function testZeroFlagRequiresAPresentRowAndExpiresAtItsDeadline() public {
        address account = address(0x1234);
        bytes memory callData = abi.encodeCall(PhEvm.riskSignal, (FLAGS, bytes32(uint256(0x1234))));
        vm.warp(119);
        vm.mockCall(address(ph), callData, abi.encode(0, 0, 0));
        assertFalse(allowsDeposit(account));
        vm.mockCall(address(ph), callData, abi.encode(1, 90, NO_EXPIRY));
        assertFalse(allowsDeposit(account));
        vm.mockCall(address(ph), callData, abi.encode(0, 90, 120));
        assertTrue(allowsDeposit(account));
        vm.mockCall(address(ph), callData, abi.encode(0, 90, 119));
        assertFalse(allowsDeposit(account));
    }
}
