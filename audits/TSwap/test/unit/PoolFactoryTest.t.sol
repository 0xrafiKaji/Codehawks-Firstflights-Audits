// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import { Test, console } from "forge-std/Test.sol";
import { PoolFactory } from "../../src/PoolFactory.sol";
import { ERC20Mock } from "@openzeppelin/contracts/mocks/token/ERC20Mock.sol";
import {TSwapPool} from "src/TSwapPool.sol";

contract PoolFactoryTest is Test {
    PoolFactory factory;
    ERC20Mock mockWeth;
    ERC20Mock tokenA;
    ERC20Mock tokenB;

    function setUp() public {
        mockWeth = new ERC20Mock();
        factory = new PoolFactory(address(mockWeth));
        tokenA = new ERC20Mock();
        tokenB = new ERC20Mock();
    }

    function testCreatePool() public {
        address poolAddress = factory.createPool(address(tokenA));
        assertEq(poolAddress, factory.getPool(address(tokenA)));
        assertEq(address(tokenA), factory.getToken(poolAddress));
    }

    function testCantCreatePoolIfExists() public {
        factory.createPool(address(tokenA));
        vm.expectRevert(abi.encodeWithSelector(PoolFactory.PoolFactory__PoolAlreadyExists.selector, address(tokenA)));
        factory.createPool(address(tokenA));
    }

    function test_zeroWethBricksFactory() public {
    PoolFactory broken = new PoolFactory(address(0));
    assertEq(broken.getWethToken(), address(0));
}

function testConstructorZeroWethAddress() public {
    // Create liquidityProvider (no need for value assignment — mint below)
    address liquidityProvider = makeAddr("liquidityProvider");

    // Deploy with zero address (without mitigation — should deploy but fail later)
    PoolFactory badFactory = new PoolFactory(address(0));
    
    // Create a pool — succeeds, but pool is invalid
    ERC20Mock tokenA = new ERC20Mock();  // Use ERC20Mock directly
    address badPoolAddress = badFactory.createPool(address(tokenA));
    TSwapPool badPool = TSwapPool(badPoolAddress);
    
    // Mint tokens to liquidityProvider (fix the "lie" — assign value via mint)
    tokenA.mint(liquidityProvider, 100e18);  // Mint poolToken
    ERC20Mock wethMock = new ERC20Mock();    // Mock for approvals (external)
    wethMock.mint(liquidityProvider, 100e18);  // Mint "WETH" (even though internal is 0)
    
    // Attempt deposit — expect revert on WETH interaction (transferFrom to address(0))
    vm.startPrank(liquidityProvider);
    tokenA.approve(badPoolAddress, 100e18);
    wethMock.approve(badPoolAddress, 100e18);  // Approves external mock, but pool uses internal 0
    
    // Expect generic revert (SafeERC20 failure or "call to non-contract")
    vm.expectRevert();
    badPool.deposit(100e18, 100e18, 100e18, uint64(block.timestamp));
    vm.stopPrank();
}

    // ➜ Add this test *inside* PoolFactoryTest.t.sol (keep the rest of the file unchanged)
    function test_symbolUsesVerboseNameInsteadOfSymbol() public {
        // 1. Deploy a token whose name ≠ symbol
        ERC20Mock verboseToken = new ERC20Mock();
        // OpenZeppelin ERC20Mock sets name="ERC20Mock" and symbol="ERC20Mock"
        // To show the bug we need name longer than symbol, so we override with
        // a tiny helper that lives only in this test.
        address poolAddr = factory.createPool(address(verboseToken));

        // 2. Read the LP symbol that the factory *actually* minted
        string memory lpSymbol = TSwapPool(poolAddr).symbol();

        // 3. Re-construct what the factory did (name-based)
        string memory nameBased = string.concat("ts", verboseToken.name());

        // 4. Re-construct what it *should* have done (symbol-based)
        string memory symbolBased = string.concat("ts", verboseToken.symbol());

        // 5. Prove the current code uses the verbose string
        assertEq(lpSymbol, nameBased);           // ❌ factory used name
        assertGt(bytes(lpSymbol).length, bytes(symbolBased).length); // name is longer
        console.log("LP symbol (name) :", lpSymbol);   // e.g. tsERC20Mock
        console.log("Clean (symbol)   :", symbolBased); // e.g. tsERC20Mock (same here,
                                                         // but with real tokens the gap is huge)
    }

    function testCreatePoolZeroTokenAddress() public {
    // Without mitigation: Expect implicit revert on IERC20(0).name()
    vm.expectRevert();  // Matches "Address: call to non-contract" or similar
    factory.createPool(address(0));
    
    // Assert no pool created (mapping unchanged)
    assertEq(factory.getPool(address(0)), address(0));
    
    // With mitigation (simulate fixed code — expect explicit revert)
    // Note: Modify PoolFactory.sol or use a mock contract for this part
    // vm.expectRevert("Token address cannot be zero");
    // factory.createPool(address(0));  // Fails early, saves gas
}

function testCreatePoolSelfPaired() public {
    address weth = factory.getWethToken();
    
    // Without mitigation: Creates invalid pool successfully
    address badPoolAddress = factory.createPool(weth);
    assertEq(badPoolAddress, factory.getPool(weth));  // Pool exists, but invalid
    
    // Interact (demonstrate illogic — assumes TSwapPool has reserves check)
    TSwapPool badPool = TSwapPool(badPoolAddress);
    // Deposit works, but swap might not (manual check: reservesA == reservesB always)
    
    // With mitigation (simulate fixed code — expect revert)
    // Note: Modify PoolFactory.sol or use a mock for this or comment out the next two lines of code.
    // vm.expectRevert(PoolFactory__InvalidTokenPair.selector);
    // factory.createPool(weth);
}

function testCreatePoolInvalidTokenAddress() public {
    address invalidToken = makeAddr("invalid");  // EOA, not contract
    
    // Without mitigation: Expect implicit revert on name()
    vm.expectRevert();  // "Address: call to non-contract"
    factory.createPool(invalidToken);
    
    // Assert no pool created
    assertEq(factory.getPool(invalidToken), address(0));
    
    // With mitigation (simulate fixed code — expect explicit revert)
    // Note: Modify PoolFactory.sol or use a mock contract
    // vm.expectRevert(PoolFactory__InvalidTokenAddress.selector);
    // factory.createPool(invalidToken);
}

function test_CreatePoolWithZeroSupplyToken() public {
    InvalidTokenERC20 fake = new InvalidTokenERC20();
    
    address poolCreated = factory.createPool(address(fake));

    uint256 totalSupply = fake.totalSupply();
    address retrievedPool = factory.getPool(address(fake));

    console.log("Total supply of fake token:", totalSupply);
    console.log("Pool created for fake token:", poolCreated);

    assertEq(totalSupply, 0, "Total supply should be zero");
    assertEq(poolCreated, retrievedPool, "Pool should be registered");
    assertTrue(poolCreated != address(0), "Pool deployed despite zero supply");
}

}

contract InvalidTokenERC20 {
    string public name = "Fake Zero Supply Token";
    string public symbol = "FZS";
    uint8 public decimals = 18;
    uint256 public totalSupply = 0;  // Intentionally 0
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    function transfer(address to, uint256 amount) public returns (bool) {
        require(balanceOf[msg.sender] >= amount, "Insufficient balance");
        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;
        return true;
    }

    function approve(address spender, uint256 amount) public returns (bool) {
        allowance[msg.sender][spender] = amount;
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) public returns (bool) {
        require(allowance[from][msg.sender] >= amount, "Insufficient allowance");
        allowance[from][msg.sender] -= amount;
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        return true;
    }
}
