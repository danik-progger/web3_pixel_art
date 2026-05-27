# Pixel Canvas

On-chain 16×16 pixel art canvas. Each pixel change is a blockchain transaction.

Built with SvelteKit + viem + Solidity.

## Stack

- **Frontend:** SvelteKit 5 + TypeScript + Tailwind CSS
- **Blockchain:** Ethereum (Anvil / Base Sepolia)
- **Web3:** viem — read/write contracts, event subscriptions
- **Contract:** Solidity (deployed via Remix IDE)

## Quick Start

### 1. Start local chain

```bash
anvil
```

Leave the terminal open.

### 2. Set environment

Copy `.env.example` to `.env`:

```bash
cp .env.example .env
```

### 3. Deploy contract

1. Open [Remix IDE](https://remix.ethereum.org)
2. Create `contracts/PixelCanvas.sol` and paste code from `contracts/PixelCanvas.sol`
3. Compile → Deploy with **Browser Extension** → select **Anvil Local** in MetaMask
4. Copy deployed contract address into `.env`:

```
PUBLIC_CONTRACT_ADDRESS=0xYourDeployedAddress
```

### 4. Run

```bash
bun install
bun run dev
```

Connect MetaMask (Anvil Local, Chain ID 31337) and start painting.

## Scripts

| Command | Description |
|---|---|
| `bun run dev` | Start dev server |
| `bun run build` | Production build |
| `bun run preview` | Preview production build |
| `bun run check` | Type-check with svelte-check |

## Contract

`contracts/PixelCanvas.sol` stores 256 pixels (16×16) as `uint256` colors (0xRRGGBB). Functions:

- `setPixel(index, color)` — write a pixel (costs gas)
- `getCanvas()` — read all 256 pixels (free)
- `getPixel(index)` — read a single pixel
- `PixelChanged` event for real-time updates

## Moving to Testnet / Mainnet

Swap `localAnvil` chain config and RPC in `+page.svelte` to use Base Sepolia or any EVM chain.
