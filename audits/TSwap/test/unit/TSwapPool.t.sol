// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import { Test, console } from "forge-std/Test.sol";
import { TSwapPool } from "../../src/PoolFactory.sol";
import { ERC20Mock } from "@openzeppelin/contracts/mocks/token/ERC20Mock.sol";
import { IERC20 } from "@openzeppelin/contracts/interfaces/IERC20.sol";

contract TSwapPoolTest is Test {
    TSwapPool pool;
    ERC20Mock poolToken;
    ERC20Mock weth;

    address liquidityProvider = makeAddr("liquidityProvider");
    address user = makeAddr("user");

    function setUp() public {
        poolToken = new ERC20Mock();
        weth = new ERC20Mock();
        pool = new TSwapPool(address(poolToken), address(weth), "LTokenA", "LA");

        weth.mint(liquidityProvider, 200e18);
        poolToken.mint(liquidityProvider, 200e18);

        weth.mint(user, 10e18);
        poolToken.mint(user, 10e18);
    }

    function testDeposit() public {
        vm.startPrank(liquidityProvider);
        weth.approve(address(pool), 100e18);
        poolToken.approve(address(pool), 100e18);
        pool.deposit(100e18, 100e18, 100e18, uint64(block.timestamp));

        assertEq(pool.balanceOf(liquidityProvider), 100e18);
        assertEq(weth.balanceOf(liquidityProvider), 100e18);
        assertEq(poolToken.balanceOf(liquidityProvider), 100e18);

        assertEq(weth.balanceOf(address(pool)), 100e18);
        assertEq(poolToken.balanceOf(address(pool)), 100e18);
    }

    function testDepositSwap() public {
        vm.startPrank(liquidityProvider);
        weth.approve(address(pool), 100e18);
        poolToken.approve(address(pool), 100e18);
        pool.deposit(100e18, 100e18, 100e18, uint64(block.timestamp));
        vm.stopPrank();

        vm.startPrank(user);
        poolToken.approve(address(pool), 10e18);
        // After we swap, there will be ~110 tokenA, and ~91 WETH
        // 100 * 100 = 10,000
        // 110 * ~91 = 10,000
        uint256 expected = 9e18;

        pool.swapExactInput(poolToken, 10e18, weth, expected, uint64(block.timestamp));
        assert(weth.balanceOf(user) >= expected);
    }

    function testWithdraw() public {
        vm.startPrank(liquidityProvider);
        weth.approve(address(pool), 100e18);
        poolToken.approve(address(pool), 100e18);
        pool.deposit(100e18, 100e18, 100e18, uint64(block.timestamp));

        pool.approve(address(pool), 100e18);
        pool.withdraw(100e18, 100e18, 100e18, uint64(block.timestamp));

        assertEq(pool.totalSupply(), 0);
        assertEq(weth.balanceOf(liquidityProvider), 200e18);
        assertEq(poolToken.balanceOf(liquidityProvider), 200e18);
    }

    function testCollectFees() public {
        vm.startPrank(liquidityProvider);
        weth.approve(address(pool), 100e18);
        poolToken.approve(address(pool), 100e18);
        pool.deposit(100e18, 100e18, 100e18, uint64(block.timestamp));
        vm.stopPrank();

        vm.startPrank(user);
        uint256 expected = 9e18;
        poolToken.approve(address(pool), 10e18);
        pool.swapExactInput(poolToken, 10e18, weth, expected, uint64(block.timestamp));
        vm.stopPrank();

        vm.startPrank(liquidityProvider);
        pool.approve(address(pool), 100e18);
        pool.withdraw(100e18, 90e18, 100e18, uint64(block.timestamp));
        assertEq(pool.totalSupply(), 0);
        assert(weth.balanceOf(liquidityProvider) + poolToken.balanceOf(liquidityProvider) > 400e18);
    }

    // Assume poolToken is defined in setUp
/* function testConstructorZeroWeth() public {
    vm.expectRevert("WETH address cannot be zero");  // If mitigation added in constructor
    new TSwapPool(address(poolToken), address(0), "LTokenA", "LA");
    
    // Without mitigation: deploys, but test functionality
    TSwapPool badPool = new TSwapPool(address(poolToken), address(0), "LTokenA", "LA");
    vm.expectRevert();  // Example: deposit fails on weth.transferFrom
    vm.prank(liquidityProvider);
    badPool.deposit(100e18, 100e18, 100e18, uint64(block.timestamp));
} */

function testConstructorZeroWeth() public {
    // Deploy with zero WETH - should succeed (missing check)
    TSwapPool badPool = new TSwapPool(address(poolToken), address(0), "LTokenA", "LA");

    // Setup approvals (using valid mocks, but badPool's internal weth is zero)
    vm.startPrank(liquidityProvider);
    weth.approve(address(badPool), 100e18); // This is the valid weth mock
    poolToken.approve(address(badPool), 100e18);

    // Expect revert on deposit due to zero weth internal calls (e.g., transferFrom to address(0))
    vm.expectRevert(); // Adjust to specific error if known, e.g., "Address: call to non-contract"
    badPool.deposit(100e18, 100e18, 100e18, uint64(block.timestamp));

    // Assert: No liquidity added (invariant broken)
    assertEq(badPool.balanceOf(liquidityProvider), 0);
    assertEq(weth.balanceOf(address(badPool)), 0);
    assertEq(poolToken.balanceOf(address(badPool)), 0);

    vm.stopPrank();
}

function testPoolConstructorZeroAddress() public {
    vm.expectRevert("Pool token cannot be zero");
    new TSwapPool(address(0), address(weth), "Name", "Symbol");
}

function test_DepositPastDeadlineSucceeds() public {
    uint256 wethToDeposit = 100e18;
    uint256 minLpToMint = 100e18;
    uint256 maxPoolTokens = 100e18;
    uint64 pastDeadline = uint64(block.timestamp - 1);  // Set to past timestamp
    
    vm.startPrank(liquidityProvider);
    weth.approve(address(pool), wethToDeposit);
    poolToken.approve(address(pool), maxPoolTokens);
    
    // Expect no revert despite past deadline
    pool.deposit(wethToDeposit, minLpToMint, maxPoolTokens, pastDeadline);
    
    assertEq(pool.balanceOf(liquidityProvider), 100e18, "LP tokens minted despite past deadline");
    assertEq(weth.balanceOf(address(pool)), 100e18, "WETH deposited");
    assertEq(poolToken.balanceOf(address(pool)), 100e18, "Pool tokens deposited");
    
    vm.stopPrank();

}

function test_DepositLowWethRevertsWithExtraGas() public {
    uint256 MINIMUM_WETH_LIQUIDITY = 1_000_000_000;
    uint256 lowWeth = MINIMUM_WETH_LIQUIDITY - 1;  // e.g., 999_999_999
    uint256 minLp = 1;
    uint256 maxPool = type(uint256).max;
    uint64 deadline = uint64(block.timestamp + 1 days);
    
    vm.startPrank(liquidityProvider);
    weth.approve(address(pool), lowWeth);
    poolToken.approve(address(pool), maxPool);
    
    // Expect revert with original error (includes constant)
    vm.expectRevert(abi.encodeWithSelector(
        bytes4(keccak256("TSwapPool__WethDepositAmountTooLow(uint256,uint256)")),
        MINIMUM_WETH_LIQUIDITY,
        lowWeth
    ));
    pool.deposit(lowWeth, minLp, maxPool, deadline);
    
    // Gas snapshot (manual: run `forge snapshot --match-test test_DepositLowWethRevertsWithExtraGas`)
    // Original: ~X gas on revert
    // Optimized: ~X-50 gas (no extra uint256 in data)
    
    vm.stopPrank();
}

function test_WithdrawExceedsBalanceGenericRevert() public {
    vm.startPrank(liquidityProvider);
    weth.approve(address(pool), 100 ether);  // Fix: ether unit
    poolToken.approve(address(pool), 100 ether);
    uint64 deadline = uint64(block.timestamp + 1000);  // Future deadline
    pool.deposit(100 ether, 100 ether, 100 ether, deadline);  // Mints 100 LP tokens

    uint256 inputLPAmount = 105 ether;  // Exceeds balance (105 > 100)

    vm.expectRevert();  // Expects generic ERC20InsufficientBalance revert (no custom context)
    pool.withdraw(inputLPAmount, 100 ether, 100 ether, deadline);  // Computations run before revert!
    vm.stopPrank();
}

function test_OverchargeInGetInputAmount() public {
    // Setup reserves (assume pool initialized with 100e18 each)
    uint256 outputAmount = 1e18;
    uint256 inputReserves = 100e18;
    uint256 outputReserves = 100e18;
    
    // Buggy calculation: expect ~1.0131404313951956880e19 (overcharge)
    uint256 actualInput = pool.getInputAmountBasedOnOutput(outputAmount, inputReserves, outputReserves);
    assertApproxEqAbs(actualInput, 10131404313951956880, 1e18);  // ~10.131e18
    
    // Corrected expected (manual calc for 0.3% fee): ~1.013140431395195689e18
    uint256 expectedInput = ((inputReserves * outputAmount) * 1000) / ((outputReserves - outputAmount) * 997) + 1;
    assertApproxEqAbs(expectedInput, 1013140431395195689, 1);  // Fair amount
    
    // Assert overcharge: actual ≈ expected * 10
    assertApproxEqAbs(actualInput, expectedInput * 10, 1e18);  // Confirms ~10x more
}

function testMissingMaxInputParam() public {
    // First, add liquidity to avoid zero reserves revert
    vm.startPrank(liquidityProvider);
    weth.approve(address(pool), 100e18);
    poolToken.approve(address(pool), 100e18);
    pool.deposit(100e18, 100e18, 100e18, uint64(block.timestamp));
    vm.stopPrank();

    // Fix: Mint enough to user (due to overcharge bug, needs >10e18)
    poolToken.mint(user, 100e18);  // Increase from 10e18 to cover ~10.13e18 input

    // Fix: Prank as user and approve pool
    vm.startPrank(user);
    poolToken.approve(address(pool), type(uint256).max);

    // Current signature: No maxInputAmount, compiles but unprotected
    uint256 inputUsed = pool.swapExactOutput(poolToken, weth, 1e18, uint64(block.timestamp));
    assertGt(inputUsed, 0); // Swap succeeds without limit param

    vm.stopPrank();

    // Simulate addition: (Comment: Modify sol to include param, then uncomment)
    // pool.swapExactOutput(poolToken, weth, 1e18, 2e18 /* max */, uint64(block.timestamp)); // Now supports limit
}

function testMissingSlippageCheck() public {
    // Add liquidity
    vm.startPrank(liquidityProvider);
    weth.approve(address(pool), 100e18);
    poolToken.approve(address(pool), 100e18);
    pool.deposit(100e18, 100e18, 100e18, uint64(block.timestamp));
    vm.stopPrank();

    // Fix: Mint enough to user for manipulation + swap (needs >900e18 + 101e18)
    poolToken.mint(user, 1000e18); // Enough for transfer (900e18) + overpaid swap (~101e18)

    uint256 outputAmount = 1e18;
    uint256 initialInput = pool.getInputAmountBasedOnOutput(outputAmount, 100e18, 100e18); // ~10.13e18 (with bug)

    // Front-run: manipulate reserves (as user/attacker)
    vm.startPrank(user);
    poolToken.approve(address(pool), 900e18);
    poolToken.transfer(address(pool), 900e18); // Add to reserves (simulate manipulation)

    // Fix: Approve for the swap (reuse prank)
    poolToken.approve(address(pool), type(uint256).max);

    // User swap: overpays without check
    uint256 actualInput = pool.swapExactOutput(poolToken, weth, outputAmount, uint64(block.timestamp));
    assertGt(actualInput, initialInput * 9); // Overpays ~10x due to manipulation + bug (adjust if bug fixed)

    vm.stopPrank();

    // With check (simulate: Modify sol to add param & check, expect revert if > max)
    // vm.expectRevert(TSwapPool__InputTooHigh.selector);
    // pool.swapExactOutput(poolToken, weth, outputAmount, initialInput, uint64(block.timestamp));
}

function testSellPoolTokensReversedLogic() public {
    // Add liquidity
    vm.startPrank(liquidityProvider);
    weth.approve(address(pool), 100e18);
    poolToken.approve(address(pool), 100e18);
    pool.deposit(100e18, 100e18, 100e18, uint64(block.timestamp));
    vm.stopPrank();

    // Mint/approve for user (enough for inflated input ~10e18)
    poolToken.mint(user, 100e18);
    vm.prank(user);
    poolToken.approve(address(pool), type(uint256).max);

    // Pre balances
    uint256 prePoolBalance = poolToken.balanceOf(user);
    uint256 preWethBalance = weth.balanceOf(user);

    // Call as user
    vm.prank(user);
    uint256 returnedValue = pool.sellPoolTokens(1e18);  // Param: 1e18 (intended input, but used as output)

    // Post balances
    uint256 postPoolBalance = poolToken.balanceOf(user);
    uint256 postWethBalance = weth.balanceOf(user);

    // Calculate actuals
    uint256 spentPool = prePoolBalance - postPoolBalance;  // ~10.13e18 (input)
    uint256 receivedWeth = postWethBalance - preWethBalance;  // 1e18 (output)

    // Assert reversal: Received fixed WETH == param (wrong for "sell pool tokens")
    assertEq(receivedWeth, 1e18);

    // Assert spent > param (variable input, shows bug)
    assertGt(spentPool, 1e18);

    // Assert return is input spent, not weth (NatSpec wrong)
    assertEq(returnedValue, spentPool);
    assertNotEq(returnedValue, receivedWeth);  // Proves mismatch
}

function testSwapGiveawayDrain() public {
    // Setup liquidity
    vm.startPrank(liquidityProvider);
    weth.approve(address(pool), 100e18);
    poolToken.approve(address(pool), 100e18);
    pool.deposit(100e18, 100e18, 100e18, uint64(block.timestamp));
    vm.stopPrank();

    // Mint/approve for attacker (user) — enough for 20 minimal swaps (2 cycles)
    weth.mint(user, 100e18);  // Input token for swaps
    vm.prank(user);
    weth.approve(address(pool), type(uint256).max);

    // Pre balances (check outputToken = poolToken for giveaway)
    uint256 prePoolTokenBalance = poolToken.balanceOf(user);
    uint256 prePoolReserves = poolToken.balanceOf(address(pool));  // To show drain

    // Exploit: 10 minimal swaps to trigger giveaway (one cycle)
    vm.startPrank(user);
    for (uint i = 0; i < 10; i++) {
        pool.swapExactInput(weth, 1, poolToken, 0, uint64(block.timestamp));  // Input weth, output poolToken (minimal)
    }
    vm.stopPrank();

    // Post one cycle
    uint256 postPoolTokenBalance = poolToken.balanceOf(user);
    uint256 gain = postPoolTokenBalance - prePoolTokenBalance;
    assertEq(gain, 1_000_000_000_000_000_000);  // Gained 1e18 poolToken from giveaway (minimal swaps output 0)

    // Assert drain: Pool lost 1e18 poolToken
    uint256 postPoolReserves = poolToken.balanceOf(address(pool));
    assertEq(prePoolReserves - postPoolReserves, 1_000_000_000_000_000_000);

    // Repeat for second cycle to prove unbounded drain
    prePoolReserves = postPoolReserves;  // Update
    prePoolTokenBalance = postPoolTokenBalance;

    vm.startPrank(user);
    for (uint i = 0; i < 10; i++) {
        pool.swapExactInput(weth, 1, poolToken, 0, uint64(block.timestamp));
    }
    vm.stopPrank();

    // Assert second giveaway
    gain = poolToken.balanceOf(user) - prePoolTokenBalance;
    assertEq(gain, 1_000_000_000_000_000_000);

    // Total drain: 2e18 from pool
    assertEq(prePoolReserves - poolToken.balanceOf(address(pool)), 1_000_000_000_000_000_000);
}

function testInvariantBroken() public {
    vm.startPrank(liquidityProvider);
    weth.approve(address(pool), 100e18);
    poolToken.approve(address(pool), 100e18);
    pool.deposit(100e18, 100e18, 100e18, uint64(block.timestamp));
    vm.stopPrank();

    uint256 outputWeth = 1e17;

    vm.startPrank(user);
    poolToken.approve(address(pool), type(uint256).max);
    poolToken.mint(user, 100e18);
    pool.swapExactOutput(poolToken, weth, outputWeth, uint64(block.timestamp));
    pool.swapExactOutput(poolToken, weth, outputWeth, uint64(block.timestamp));
    pool.swapExactOutput(poolToken, weth, outputWeth, uint64(block.timestamp));
    pool.swapExactOutput(poolToken, weth, outputWeth, uint64(block.timestamp));
    pool.swapExactOutput(poolToken, weth, outputWeth, uint64(block.timestamp));
    pool.swapExactOutput(poolToken, weth, outputWeth, uint64(block.timestamp));
    pool.swapExactOutput(poolToken, weth, outputWeth, uint64(block.timestamp));
    pool.swapExactOutput(poolToken, weth, outputWeth, uint64(block.timestamp));
    pool.swapExactOutput(poolToken, weth, outputWeth, uint64(block.timestamp));

    int256 startingY = int256(weth.balanceOf(address(pool)));
    int256 expectedDeltaY = int256(-1) * int256(outputWeth);

    pool.swapExactOutput(poolToken, weth, outputWeth, uint64(block.timestamp));
    vm.stopPrank();

    uint256 endingY = weth.balanceOf(address(pool));
    int256 actualDeltaY = int256(endingY) - int256(startingY);
    assertEq(actualDeltaY, expectedDeltaY);
}

function test_InitialDepositImbalanceExploitable() public {
    // Scammer pranks as first depositor
    vm.startPrank(liquidityProvider);
    weth.approve(address(pool), 100e18);
    // Zero paired token - imbalanced deposit
    pool.deposit(100e18, 0, 0, uint64(block.timestamp + 1000));  // Succeeds, reserves: WETH=100e18, tokenA=0
    vm.stopPrank();

    // Verify imbalance
    uint256 tokenAReserves = poolToken.balanceOf(address(pool));
    assertEq(tokenAReserves, 0, "Zero paired tokens create exploitable imbalance");

    console.log("Imbalanced initial pool created, vulnerable to scammer manipulation");
}

function test_DepositWithZeroMinMaxParams() public {
    vm.startPrank(liquidityProvider);
    weth.approve(address(pool), 100 ether);
    // No poolToken approval needed for initial

    // Deposit with zero min/max - should succeed but create invalid state
    uint256 minted = pool.deposit(100 ether, 0, 0, uint64(block.timestamp + 1000));
    
    vm.stopPrank();

    // Verify: Minted LP but zero paired tokens (unbalanced)
    uint256 tokenReserves = poolToken.balanceOf(address(pool));
    assertEq(tokenReserves, 0, "Zero max allows unbalanced deposit");
    assertGt(minted, 0, "Zero min allows minting despite invalid state");

    console.log("Deposit succeeded with zero min/max, creating unusable pool");
}

function test_getOutputWithZeroInputReserves() public {
    vm.startPrank(liquidityProvider);
    weth.approve(address(pool), 100 ether);
    poolToken.approve(address(pool), 100 ether);
    uint64 deadline = uint64(block.timestamp + 1000);  // Future deadline
    pool.deposit(100 ether, 100 ether, 100 ether, deadline);

    console.log("WETH Reserves:", weth.balanceOf(address(pool)));
    console.log("PoolToken Reserves:", poolToken.balanceOf(address(pool)));

    vm.startPrank(user);
    uint256 input = 10 ether;
    weth.approve(address(pool), input);
    uint256 wethReserves = 0;  // Simulate zero input reserves
    uint256 poolTokenReserves = poolToken.balanceOf(address(pool));

    uint256 getOutput = pool.getOutputAmountBasedOnInput(input, wethReserves, poolTokenReserves);

    console.log("Get Output Amount Based On Input:", getOutput);

    uint256 expectedOutput = 9066108938801491315;  // Normal case reference (inflated here)
    
    assertGt(getOutput, expectedOutput, "Output amount should be inflated/full due to zero input reserves");
    
    vm.stopPrank();

    }

function test_getInputWithZeroInputReserves() public {
    vm.startPrank(liquidityProvider);
    weth.approve(address(pool), 100 ether);
    poolToken.approve(address(pool), 100 ether);
    uint64 deadline = uint64(block.timestamp + 1000);  // Future deadline
    pool.deposit(100 ether, 100 ether, 100 ether, deadline);

    console.log("WETH Reserves:", weth.balanceOf(address(pool)));
    console.log("PoolToken Reserves:", poolToken.balanceOf(address(pool)));

    vm.startPrank(user);
    uint256 output = 10 ether;  // Desired output
    poolToken.approve(address(pool), output);
    uint256 wethReserves = 0;  // Simulate zero input reserves
    uint256 poolTokenReserves = poolToken.balanceOf(address(pool));

    uint256 getInput = pool.getInputAmountBasedOnOutput(output, wethReserves, poolTokenReserves);

    console.log("Get Input Amount Based On Output:", getInput);

    uint256 expectedInput = 0;  // Wrong result: 0 input for positive output
    
    assertEq(getInput, expectedInput, "Input amount should be 0 due to zero input reserves (wrong/invalid)");
    
    vm.stopPrank();
}

function test_getInputAmountBasedOnOutputWrongMultiplier() public {
    vm.startPrank(liquidityProvider);
    weth.approve(address(pool), 100 ether);
    poolToken.approve(address(pool), 100 ether);
    uint64 deadline = uint64(block.timestamp + 1000);
    pool.deposit(100 ether, 100 ether, 100 ether, deadline);  // Balanced pool: 100 WETH, 100 PoolToken

    vm.startPrank(user);
    uint256 desiredOutput = 10 ether;  // Desired PoolToken output
    uint256 inputReserves = weth.balanceOf(address(pool));  // 100 ether
    uint256 outputReserves = poolToken.balanceOf(address(pool));  // 100 ether

    uint256 getInput = pool.getInputAmountBasedOnOutput(desiredOutput, inputReserves, outputReserves);

    console.log("Quoted Input for 10 ether Output:", getInput);

    uint256 correctInput = 11144544745347152568;  
    uint256 wrongInput = 111445447453471525688;  
    
    assertEq(getInput, wrongInput, "Input quoted is 10x inflated due to wrong multiplier");
    assertGt(getInput, correctInput, "Quoted input should be inflated due to wrong multiplier");
    vm.stopPrank();
}

function test_sellPoolTokensWrongDirection() public {
    // Setup: Balanced pool with liquidity
    vm.startPrank(liquidityProvider);
    weth.approve(address(pool), 100e18);
    poolToken.approve(address(pool), 100e18);
    pool.deposit(100e18, 100e18, 100e18, uint64(block.timestamp));
    vm.stopPrank();

    // Mint/approve for user (enough for inflated input ~10e18)
    poolToken.mint(user, 100e18);
    vm.prank(user);
    poolToken.approve(address(pool), type(uint256).max);

    // Pre balances
    uint256 prePoolBalance = poolToken.balanceOf(user);
    uint256 preWethBalance = weth.balanceOf(user);

    // Call as user
    vm.prank(user);
    uint256 returnedValue = pool.sellPoolTokens(10e18);  // Param: 10e18 (intended input, but used as output)

    // Post balances
    uint256 postPoolBalance = poolToken.balanceOf(user);
    uint256 postWethBalance = weth.balanceOf(user);

    // Calculate actuals
    uint256 spentPool = prePoolBalance - postPoolBalance;  // ~10.13e18 (input)
    uint256 receivedWeth = postWethBalance - preWethBalance;  // 10e18 (output)

    // Assert reversal: Received fixed WETH == param (wrong for "sell pool tokens")
    assertEq(receivedWeth, 10e18);

    // Assert spent > param (variable input, shows bug)
    assertGt(spentPool, 10e18);

    // Assert return is input spent, not weth (NatSpec wrong)
    assertEq(returnedValue, spentPool);
    assertNotEq(returnedValue, receivedWeth);  // Proves mismatch
}

}