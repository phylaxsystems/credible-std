// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import {Test} from "forge-std/Test.sol";
import {RuntimePhEvm} from "../../src/RuntimePhEvm.sol";
import {PortfolioPolicy} from "../../examples/tee-runtime/src/PortfolioPolicy.a.sol";

contract RuntimeAssertionTest is Test {
    PortfolioPolicy policy;
    address constant HOST = address(uint160(uint256(keccak256("CredibleRuntimePhEvm.v1"))));

    function setUp() public {
        policy = new PortfolioPolicy();
        vm.mockCall(
            HOST,
            abi.encodeWithSelector(RuntimePhEvm.snapshot.selector),
            abi.encode(uint256(200), uint256(1), bytes32(uint256(1)), uint64(100))
        );
        signal(true, false, true);
    }

    function signal(bool exists, bool stale, bool measured) internal {
        vm.mockCall(
            HOST,
            abi.encodeWithSelector(
                RuntimePhEvm.riskUint256.selector, keccak256("portfolio"), keccak256("maxExposure"), uint64(30)
            ),
            abi.encode(uint256(100), exists, stale, measured)
        );
    }

    function action(address target, uint256 value, bytes memory data, bool recovery) internal {
        vm.mockCall(
            HOST, abi.encodeWithSelector(RuntimePhEvm.action.selector), abi.encode(target, value, data, recovery)
        );
    }

    function normal(uint256 beforeExposure, uint256 next, bool recovery) internal {
        action(address(1), 0, abi.encodeWithSignature("rebalance(uint256,uint256)", beforeExposure, next), recovery);
    }

    function testNormalAndRecovery() public {
        policy.triggers();
        normal(200, 80, false);
        policy.check();
        normal(200, 150, false);
        vm.expectRevert(PortfolioPolicy.ExposureLimit.selector);
        policy.check();
        normal(200, 150, true);
        policy.check();
        normal(200, 200, true);
        vm.expectRevert(PortfolioPolicy.NotReducing.selector);
        policy.check();
    }

    function testSignalFailures() public {
        normal(200, 80, false);
        signal(false, false, true);
        vm.expectRevert(PortfolioPolicy.StaleSignal.selector);
        policy.check();
        signal(true, true, true);
        vm.expectRevert(PortfolioPolicy.StaleSignal.selector);
        policy.check();
        signal(true, false, false);
        vm.expectRevert(PortfolioPolicy.StaleSignal.selector);
        policy.check();
    }

    function testInvalidActions() public {
        action(address(0), 0, new bytes(68), false);
        vm.expectRevert(PortfolioPolicy.InvalidAction.selector);
        policy.check();
        action(address(1), 1, new bytes(68), false);
        vm.expectRevert(PortfolioPolicy.InvalidAction.selector);
        policy.check();
        action(address(1), 0, new bytes(4), false);
        vm.expectRevert(PortfolioPolicy.InvalidAction.selector);
        policy.check();
        action(address(1), 0, new bytes(68), false);
        vm.expectRevert(PortfolioPolicy.InvalidAction.selector);
        policy.check();
        normal(199, 80, false);
        vm.expectRevert(PortfolioPolicy.InvalidAction.selector);
        policy.check();
    }

    function testFuzzRecoveryStrictlyReduces(uint128 next) public {
        normal(200, next, true);
        if (next >= 200) vm.expectRevert(PortfolioPolicy.NotReducing.selector);
        policy.check();
    }
}
