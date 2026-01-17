# Token Vesting Contract

A secure, time-locked token distribution contract for implementing vesting schedules on Stacks/Clarity.

## Features

- **Time-Locked Distribution**: Enforces cliff and vesting periods
- **Non-Reentrant**: Prevents claiming more than vested amount
- **Emergency Pause**: Owner can halt new schedules
- **Precision Calculations**: 1M precision for accurate distributions
- **Security Audited**: Comprehensive error handling and input validation

## Contract Functions

### `create-vesting-schedule`
Initialize a new vesting schedule for a beneficiary.

**Parameters:**
- `beneficiary`: Recipient principal address
- `total-amount`: Total tokens to distribute
- `cliff-blocks`: Blocks until vesting begins
- `duration-blocks`: Total vesting duration

**Returns:** `(ok true)` or error code

### `claim-vested-tokens`
Withdraw available vested tokens (called by beneficiary).

**Returns:** `(ok true)` or error code

### `get-vested-amount`
Read-only function to check currently vested balance.

**Parameters:**
- `beneficiary`: Account to check

**Returns:** Vested amount as uint

## Deployment

```bash
# Local development
clarinet contract test token-vesting

# Deploy to local chain
clarinet deployments create token-vesting
```

## Security Considerations

1. **Time-Lock Enforcement**: Tokens cannot be claimed before cliff period
2. **State Validation**: All state changes validated before execution
3. **Reentrant Protection**: Claimed amounts tracked to prevent double-claims
4. **Owner Controls**: Only owner can create schedules and pause contract
5. **Error Codes**: Comprehensive error codes for debugging and validation

## Testing

```bash
clarinet test
```

## License

MIT
