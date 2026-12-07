// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {RuntimeAssertion} from "../../../src/RuntimeAssertion.sol";

/// @notice Minimal portfolio adapter policy: cap normal exposure, permit reduction.
contract PortfolioPolicy is RuntimeAssertion {
    error StaleSignal();
    error InvalidAction();
    error ExposureLimit();
    error NotReducing();

    function check() external view override {
        (uint256 cap, bool exists, bool stale, bool measured) =
            runtime.riskUint256(keccak256("portfolio"), keccak256("maxExposure"), 30);
        if (!exists || stale || !measured) revert StaleSignal();
        (address target, uint256 value, bytes memory data, bool recovery) = runtime.action();
        if (target == address(0) || value != 0 || data.length != 68) revert InvalidAction();
        bytes4 selector;
        assembly { selector := mload(add(data, 32)) }
        if (selector != bytes4(keccak256("rebalance(uint256,uint256)"))) revert InvalidAction();
        uint256 beforeExposure;
        uint256 afterExposure;
        assembly {
            beforeExposure := mload(add(data, 36))
            afterExposure := mload(add(data, 68))
        }
        (uint256 current,,,) = runtime.snapshot();
        if (current != beforeExposure) revert InvalidAction();
        if (recovery) {
            if (afterExposure >= current) revert NotReducing();
        } else if (afterExposure > cap) {
            revert ExposureLimit();
        }
    }
}
