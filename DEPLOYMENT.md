# Deployment Instructions for The Wall Smart Contract

## Prerequisites

1. Install dependencies:
   ```bash
   forge install
   ```

2. Set up environment variables:
   - `PRIVATE_KEY`: Your deployer private key (without 0x prefix)
   - `BASESCAN_API_KEY`: API key for Base network verification

   Create a `.env` file:
   ```
   PRIVATE_KEY=your_private_key_here
   BASESCAN_API_KEY=your_basescan_api_key_here
   ```

## Deployment Commands

### Deploy to Base Sepolia (Testnet)

```bash
forge script script/DeployTheWall.s.sol \
  --rpc-url https://sepolia.base.org \
  --broadcast \
  --verify \
  --chain-id 84532
```

### Deploy to Base Mainnet

```bash
forge script script/DeployTheWall.s.sol \
  --rpc-url https://mainnet.base.org \
  --broadcast \
  --verify \
  --chain-id 8453
```

## Post-Deployment

After deployment, the script will output:
- Proxy address (use this for interactions)
- Implementation address

### Verification

The `--verify` flag automatically verifies the implementation contract on BaseScan.

### Upgrading the Contract

To upgrade to a new version:

1. Update the contract code in `src/TheWall.sol`
2. Test the upgrade thoroughly on testnet
3. Deploy the upgrade:

   ```bash
   PROXY_ADDRESS=0x... forge script script/UpgradeTheWall.s.sol \
     --rpc-url <rpc_url> \
     --broadcast \
     --verify
   ```

4. Verify the upgrade was successful by checking the implementation address

## Network Information

- **Base Sepolia Testnet**:
  - Chain ID: 84532
  - RPC: https://sepolia.base.org
  - Explorer: https://sepolia.basescan.org

- **Base Mainnet**:
  - Chain ID: 8453
  - RPC: https://mainnet.base.org
  - Explorer: https://basescan.org

## Security Notes

- Always test thoroughly on testnet before mainnet deployment
- Verify contract source code on BaseScan
- Keep upgrade keys secure
- Monitor contract activity post-deployment