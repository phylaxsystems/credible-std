// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @notice Experimental, read-only host calls for the TEE policy runtime.
/// @dev NOT implemented by the standard PhEvm transaction executor. The standalone
/// runtime intercepts this separate address. Missing/unknown calls fail closed.
interface RuntimePhEvm {
    /// @notice Read a uint256 signal from the immutable evaluation snapshot.
    /// @dev Missing, future-dated, and expired entries are stale. A measured entry
    /// was produced through the runtime's configured workload; it is not proof
    /// that an upstream data provider told the truth.
    function riskUint256(bytes32 dataset, bytes32 key, uint64 maxAge)
        external
        view
        returns (uint256 value, bool exists, bool stale, bool measured);

    /// @notice Exact proposed call; recovery requests still require policy approval.
    function action() external view returns (address target, uint256 value, bytes memory data, bool recovery);

    /// @notice Portfolio adapter snapshot, pinned to one RPC block hash.
    function snapshot()
        external
        view
        returns (uint256 exposure, uint256 blockNumber, bytes32 blockHash, uint64 observedAt);

    /// @notice Hash of the configured workload identity, bound in session attestation.
    function workloadHash() external view returns (bytes32);

    /// @notice Commitment to the input supplied to this workload invocation.
    function inputHash() external view returns (bytes32);
}
