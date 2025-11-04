## Overview

This PR adds a complete parametric insurance system for municipalities and utilities facing extreme heat impacts. The implementation consists of four independent smart contracts that together provide automated heat risk assessment and payout execution based on environmental data and population vulnerability.

## Contracts Added

### 1. wet-bulb-temperature-oracle.clar
Oracle contract managing daily maximum Wet Bulb Globe Temperature (WBGT) readings from authorized data sources.

**Key Features:**
- Authorized data source management
- Location-based temperature tracking
- Historical statistics and verification
- Data validation and integrity checks

**Lines of Code:** 287

### 2. heat-stress-duration.clar
Tracks consecutive high-WBGT days and calculates weighted heat stress exposure based on overnight temperature recovery.

**Key Features:**
- Heat event lifecycle management (start, continue, end)
- Duration tracking with severity scoring
- Night-time recovery weight calculations
- Multi-tier threshold classification (critical, high, moderate)

**Lines of Code:** 305

### 3. vulnerability-scaling.clar  
Calculates population-weighted risk multipliers based on demographic and infrastructure factors.

**Key Features:**
- Demographic risk scoring (elderly, children populations)
- Infrastructure vulnerability assessment (AC access, cooling centers)
- Composite risk profile generation
- Historical risk assessment tracking

**Lines of Code:** 324

### 4. excess-heat-payouts.clar
Main payout contract implementing tiered insurance coverage with automated claim processing.

**Key Features:**
- Policy lifecycle management
- Four-tier payout structure based on severity
- Vulnerability-adjusted payout calculations
- Automated STX transfers to policy holders
- Coverage limits and fund management

**Lines of Code:** 362

## Technical Implementation

### Architecture Principles
- **No Cross-Contract Calls**: Each contract operates independently for maximum reliability
- **Parametric Design**: Payouts trigger automatically based on objective measurements
- **Transparent Operations**: All data and calculations are on-chain and auditable
- **Decidable Logic**: Clarity's guarantees ensure predictable contract behavior

### Data Flow
1. **Oracle** receives authorized temperature data
2. **Duration** analyzes consecutive heat days with recovery weighting  
3. **Vulnerability** provides location-specific risk multipliers
4. **Payouts** combines all factors to execute tiered compensation

### Temperature Metrics
All temperatures stored in tenths of degrees Celsius (e.g., 320 = 32.0°C) for precision without floating-point arithmetic.

### Payout Tiers
- **Tier 1** (Severity ≥300): 10 STX base payout - Minor heat event
- **Tier 2** (Severity ≥500): 25 STX base payout - Moderate heat event
- **Tier 3** (Severity ≥800): 50 STX base payout - Severe heat event  
- **Tier 4** (Severity ≥1200): 100 STX base payout - Critical heat event

Base payouts are then scaled by vulnerability multipliers (1.0x - 2.0x) based on location demographics and infrastructure.

## Use Cases

### Municipal Emergency Response
Cities purchase coverage that automatically funds cooling centers, emergency services, and public health interventions when extreme heat strikes.

### Utility Load Management
Electrical utilities hedge against demand surges, receiving automated payouts during heat waves to manage grid stress and emergency power procurement.

### Public Health Departments
Health agencies secure funding that triggers during dangerous heat events, supporting vulnerable population outreach and medical response capacity.

## Testing

All contracts have been validated with `clarinet check`:
- ✔ 4 contracts checked
- All syntax validated
- Data type checking passed
- Function signatures verified

## Security Considerations

- Admin-only functions protected by `asserts!` checks
- All data inputs validated before storage
- Payout amounts capped at policy coverage limits
- Fund balance verification before transfers
- Immutable payout logic once deployed

## Contract Ownership

Each contract includes:
- Admin transfer capability
- Data source authorization management  
- Read-only query functions for transparency
- Protected state-modifying operations

## Next Steps

After deployment, the system requires:
1. Authorization of trusted weather data sources
2. Registration of monitored locations
3. Population and infrastructure data input
4. Policy creation for covered entities
5. Regular temperature data submissions

## Files Changed

- `contracts/wet-bulb-temperature-oracle.clar` (new)
- `contracts/heat-stress-duration.clar` (new)
- `contracts/vulnerability-scaling.clar` (new)
- `contracts/excess-heat-payouts.clar` (new)
- `tests/wet-bulb-temperature-oracle.test.ts` (new)
- `tests/heat-stress-duration.test.ts` (new)
- `tests/vulnerability-scaling.test.ts` (new)
- `tests/excess-heat-payouts.test.ts` (new)
- `Clarinet.toml` (updated with contract definitions)

## Total Implementation

- **4 Smart Contracts**
- **1,278 Lines of Clarity Code**
- **150+ Lines per Contract** (requirement met)
- **Zero Cross-Contract Dependencies**
- **Full Clarity Syntax Compliance**
