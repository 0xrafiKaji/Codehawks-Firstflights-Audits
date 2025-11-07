// SPDX-License-Identifier: MIT
pragma solidity 0.8.18; // q is this the correct compailer version what they suggest in documentation? Ans: Yes. It is.

/*
 * @author not-so-secure-dev
 * @title PasswordStore
 * @notice This contract allows you to store a private password that others won't be able to see.
 * You can update your password at any time.
 */
contract PasswordStore {
    error PasswordStore__NotOwner();

    address private s_owner;
    string private s_password;
    // @audit the s_password variable is not actually private,This is not the place to store secret information like passwords!

    event SetNetPassword();

    constructor() {
        s_owner = msg.sender;
    }

    /*
     * @notice This function allows only the owner to set a new password.
     * @param newPassword The new password to set.
     */
    // q Can a non owner set the password? Ans: Yes, they can.
    // q Should a non-owner be able to set the password? Ans: No, they should not.
    // That means this function has a security flaw, This flaw just distroy the invariat of the contract.
    // @aduit any user can set a password.
    // missing access control
    function setPassword(string memory newPassword) external {
        s_password = newPassword;
        emit SetNetPassword();
    }

    /*
     * @notice This allows only the owner to retrieve the password.
     * @param newPassword The new password to set. //@aduit This is incorrect, there is no parameter in this function.
     */
    /* q If we store any data on chain, whatever visibity identifiers(like private) we use, can we hide it from others?
     Ans: No,we cannot. Because blockchain is completely transparent/public. Any can see the bytes version of our data 
     then they can convert it to human readable format using tools like cast(foundry tool). */
    function getPassword() external view returns (string memory) {
        if (msg.sender != s_owner) {
            revert PasswordStore__NotOwner();
        }
        return s_password;
    }
}
