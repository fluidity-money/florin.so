import { hashDomain, parseAbi, type Address, type PublicClient } from 'viem';
import { CONTRACTS, ROBINHOOD_TESTNET_CHAIN_ID, gasCompZapperAbi } from './borrow-contract';

export const collateralPermitAbi = parseAbi([
  'function nonces(address owner) view returns (uint256)',
  'function DOMAIN_SEPARATOR() view returns (bytes32)',
  'function eip712Domain() view returns (bytes1 fields, string name, string version, uint256 chainId, address verifyingContract, bytes32 salt, uint256[] extensions)',
]);

export const permitTypes = {
  Permit: [
    { name: 'owner', type: 'address' },
    { name: 'spender', type: 'address' },
    { name: 'value', type: 'uint256' },
    { name: 'nonce', type: 'uint256' },
    { name: 'deadline', type: 'uint256' },
  ],
} as const;

export async function prepareCollateralPermit(
  client: Pick<PublicClient, 'readContract' | 'getBlock' | 'getChainId'>,
  owner: Address,
  value: bigint,
	spender: Address = CONTRACTS.gasCompZapper,
) {
  if (value <= 0n) throw new Error('Enter SPY collateral.');
  if (await client.getChainId() !== ROBINHOOD_TESTNET_CHAIN_ID) throw new Error('Wrong permit network.');
  const block = await client.getBlock();
  const token = { address: CONTRACTS.spyToken, abi: collateralPermitAbi, blockNumber: block.number } as const;
	const zapper = { address: spender, abi: gasCompZapperAbi, blockNumber: block.number } as const;
  const [metadata, separator, nonce, collateral, borrowerOperations, weth] = await Promise.all([
    client.readContract({ ...token, functionName: 'eip712Domain' }),
    client.readContract({ ...token, functionName: 'DOMAIN_SEPARATOR' }),
    client.readContract({ ...token, functionName: 'nonces', args: [owner] }),
    client.readContract({ ...zapper, functionName: 'collToken' }),
    client.readContract({ ...zapper, functionName: 'borrowerOperations' }),
    client.readContract({ ...zapper, functionName: 'WETH' }),
  ]);
  if (collateral.toLowerCase() !== CONTRACTS.spyToken.toLowerCase()
    || borrowerOperations.toLowerCase() !== CONTRACTS.borrowerOperations.toLowerCase()
    || weth.toLowerCase() !== CONTRACTS.weth.toLowerCase()) {
    throw new Error('Unsupported GasCompZapper deployment.');
  }
  const [fields, name, version, chainId, verifyingContract, , extensions] = metadata;
  if (fields !== '0x0f' || extensions.length !== 0
    || chainId !== BigInt(ROBINHOOD_TESTNET_CHAIN_ID)
    || verifyingContract.toLowerCase() !== CONTRACTS.spyToken.toLowerCase()) {
    throw new Error('Unsupported SPY permit domain.');
  }
  const domain = { name, version, chainId, verifyingContract };
  const domainTypes = { EIP712Domain: [
    { name: 'name', type: 'string' }, { name: 'version', type: 'string' },
    { name: 'chainId', type: 'uint256' }, { name: 'verifyingContract', type: 'address' },
  ] } as const;
  if (hashDomain({ domain, types: domainTypes }).toLowerCase() !== separator.toLowerCase()) {
    throw new Error('SPY permit domain separator mismatch.');
  }
  return {
    domain, types: permitTypes, primaryType: 'Permit' as const,
		message: { owner, spender, value, nonce, deadline: block.timestamp + 1_200n },
  };
}

