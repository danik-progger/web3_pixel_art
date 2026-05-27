<script lang="ts">
    import { onMount } from "svelte";
    import "./+page.css";
    import { PUBLIC_CONTRACT_ADDRESS } from "$env/static/public";
    import { createPublicClient, createWalletClient, custom, http } from "viem";
    import { anvil } from "viem/chains";

    const localAnvil = {
        ...anvil,
        rpcUrls: {
            default: { http: ["http://127.0.0.1:8545"] },
        },
    };

    const SIZE = 16;

    const CONTRACT_ADDRESS = PUBLIC_CONTRACT_ADDRESS;

    const ABI = [
        {
            type: "function",
            name: "setPixel",
            inputs: [
                { name: "index", type: "uint256" },
                { name: "color", type: "uint256" },
            ],
            outputs: [],
            stateMutability: "nonpayable",
        },
        {
            type: "function",
            name: "getCanvas",
            inputs: [],
            outputs: [{ name: "", type: "uint256[256]" }],
            stateMutability: "view",
        },
        {
            type: "event",
            name: "PixelChanged",
            inputs: [
                { name: "painter", type: "address", indexed: true },
                { name: "index", type: "uint256", indexed: true },
                { name: "color", type: "uint256", indexed: false },
            ],
        },
    ] as const;

    let colors = $state<string[]>(Array(SIZE * SIZE).fill("#ffffff"));
    let selectedColor = $state("#000000");
    let isConnected = $state(false);
    let account = $state<string | null>(null);
    let isPending = $state(false);
    let pendingIndex = $state<number | null>(null);
    let isErasing = $state(false);

    const palette = [
        "#000000",
        "#ffffff",
        "#ff0000",
        "#ff8800",
        "#ffff00",
        "#00ff00",
        "#0088ff",
        "#0000ff",
        "#8800ff",
        "#ff00ff",
        "#ff4488",
        "#00aaaa",
        "#88ff88",
        "#aaaaaa",
        "#664400",
        "#ffccaa",
    ];

    let publicClient!: ReturnType<typeof createPublicClient>;
    let walletClient!: ReturnType<typeof createWalletClient>;
    let errorMsg = $state<string | null>(null);

    function toChainColor(hex: string): number {
        return parseInt(hex.slice(1), 16);
    }

    function fromChainColor(color: number): string {
        return "#" + color.toString(16).padStart(6, "0");
    }

    onMount(async () => {
        if (!window.ethereum) return;
        publicClient = createPublicClient({
            chain: localAnvil,
            transport: http(),
        });
        walletClient = createWalletClient({
            chain: localAnvil,
            transport: custom(window.ethereum),
        });
    });

    async function connectWallet() {
        if (!walletClient) return;
        errorMsg = null;
        try {
            const [address] = await walletClient.requestAddresses();
            account = address;
            isConnected = true;
            await fetchCanvas();
            watchEvents();
        } catch (e) {
            console.error("Connect failed", e);
            errorMsg =
                "Connection failed. Make sure MetaMask is unlocked and on Anvil Local (Chain ID 31337)";
        }
    }

    function watchEvents() {
        if (!publicClient) return;
        publicClient.watchContractEvent({
            address: CONTRACT_ADDRESS as `0x${string}`,
            abi: ABI,
            eventName: "PixelChanged",
            onLogs: (logs) => {
                for (const log of logs) {
                    const { index, color } = log.args;
                    if (index !== undefined && color !== undefined) {
                        colors[Number(index)] = fromChainColor(Number(color));
                    }
                }
                colors = [...colors];
            },
        });
    }

    const isDeployed = CONTRACT_ADDRESS && CONTRACT_ADDRESS !== "0x...";

    async function fetchCanvas() {
        if (!publicClient || !isDeployed) return;
        errorMsg = null;
        try {
            const data = await publicClient.readContract({
                address: CONTRACT_ADDRESS as `0x${string}`,
                abi: ABI,
                functionName: "getCanvas",
            });
            const arr = Array.from(data as bigint[]);
            colors = arr.map((c) => fromChainColor(Number(c)));
        } catch (e) {
            console.error("Fetch canvas failed", e);
            errorMsg =
                "Failed to read canvas. Make sure Anvil is running and MetaMask is connected to localhost:8545 (Chain ID 31337)";
        }
    }

    async function setCell(index: number) {
        if (!walletClient || !account) return;
        const color = isErasing ? 0xffffff : toChainColor(selectedColor);
        isPending = true;
        pendingIndex = index;
        colors[index] = fromChainColor(color);
        colors = [...colors];
        try {
            const hash = await walletClient.writeContract({
                address: CONTRACT_ADDRESS as `0x${string}`,
                abi: ABI,
                functionName: "setPixel",
                args: [BigInt(index), BigInt(color)],
                account: account as `0x${string}`,
                chain: localAnvil,
            });
            await publicClient.waitForTransactionReceipt({ hash });
        } catch (e) {
            console.error("setPixel failed", e);
            await fetchCanvas();
        } finally {
            isPending = false;
            pendingIndex = null;
        }
    }

    function handleMouseEnter(index: number, e: MouseEvent) {
        if (e.buttons > 0) setCell(index);
    }

    function fillColor(color: string) {
        selectedColor = color;
        isErasing = false;
    }
</script>

{#if !isConnected}
    <div class="app">
        <div class="hero">
            <h1>Pixel Canvas</h1>
            <p>On-chain pixel art</p>
            <button class="connect-btn" onclick={connectWallet}>
                <svg
                    viewBox="0 0 24 24"
                    width="20"
                    height="20"
                    fill="none"
                    stroke="currentColor"
                    stroke-width="2"
                >
                    <rect x="3" y="5" width="18" height="14" rx="2" />
                    <path d="M3 10h18" />
                </svg>
                Connect Wallet
            </button>
            <p class="hint">
                Make sure MetaMask is on <strong>Anvil Local</strong> (Chain ID 31337)
            </p>
            {#if errorMsg}
                <p class="error">{errorMsg}</p>
            {/if}
        </div>
    </div>
{:else}
    <div class="app">
        <div class="topbar">
            <div class="brand">Pixel Canvas</div>
            <div class="account">
                <span class="dot"></span>
                {account?.slice(0, 6)}...{account?.slice(-4)}
            </div>
        </div>

        <div class="toolbar">
            <div class="palette">
                <button
                    class="color-btn erase"
                    class:active={isErasing}
                    onclick={() => (isErasing = !isErasing)}
                    title="Eraser"
                >
                    <svg
                        viewBox="0 0 24 24"
                        fill="none"
                        stroke="currentColor"
                        stroke-width="2"
                    >
                        <path d="M20 20H7l-5-5 9-9 9 9-5 5Z" />
                        <path d="M18 13 6 13" />
                    </svg>
                </button>
                {#each palette as color}
                    <button
                        class="color-btn"
                        class:active={selectedColor === color && !isErasing}
                        style="background: {color}; outline-color: {color ===
                        '#ffffff'
                            ? '#666'
                            : color}"
                        onclick={() => fillColor(color)}
                    >
                        {#if selectedColor === color && !isErasing}
                            <div class="check">✓</div>
                        {/if}
                    </button>
                {/each}
                <div class="picker-wrap">
                    <input
                        type="color"
                        value={selectedColor}
                        oninput={(e) => {
                            selectedColor = (e.target as HTMLInputElement)
                                .value;
                            isErasing = false;
                        }}
                        title="Custom color"
                    />
                </div>
            </div>
        </div>

        <div class="grid-container">
            <div class="grid">
                {#each Array(SIZE) as _, row}
                    <div class="row">
                        {#each Array(SIZE) as _, col}
                            {@const index = row * SIZE + col}
                            <button
                                class="cell"
                                class:pending={isPending &&
                                    pendingIndex === index}
                                style="background: {colors[index]}"
                                onclick={() => setCell(index)}
                                onmouseenter={(e) => handleMouseEnter(index, e)}
                                aria-label="Cell ({row}, {col})"
                            ></button>
                        {/each}
                    </div>
                {/each}
            </div>
        </div>

        {#if errorMsg}
            <div class="error-msg">{errorMsg}</div>
        {/if}

        {#if !isDeployed}
            <div class="deploy-hint">
                Contract not deployed yet.<br />
                Open
                <a href="https://remix.ethereum.org" target="_blank">Remix</a>,
                deploy <code>PixelCanvas.sol</code> to Anvil, then paste the
                address in <code>.env</code> as <code>PUBLIC_CONTRACT_ADDRESS</code>.
            </div>
        {/if}

        {#if isPending}
            <div class="toast">Transaction pending...</div>
        {/if}
    </div>
{/if}
