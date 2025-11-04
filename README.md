# Heatwave-Mortality-Index-Cover

## Overview

The Heatwave-Mortality-Index-Cover project provides a parametric insurance solution for municipalities and utilities facing extreme heat impacts. This system leverages blockchain technology to create transparent, automated coverage that triggers payouts based on objective environmental data and risk assessments.

## Description

Parametric cover for municipalities and utilities facing extreme heat impacts. This smart contract system delivers automated insurance coverage that responds to extreme heat events, providing financial protection when vulnerable populations face life-threatening conditions.

## System Architecture

The system consists of four interconnected smart contracts, each handling a specific aspect of the heat risk assessment and payout calculation:

### 1. Wet Bulb Temperature Oracle (`wet-bulb-temperature-oracle.clar`)

This contract serves as the data foundation for the entire system, managing reanalysis and station data for daily maximum Wet Bulb Globe Temperature (WBGT).

**Key Functions:**
- Records daily maximum WBGT readings from authorized data sources
- Maintains historical temperature data for analysis
- Provides data verification and validation mechanisms
- Ensures data integrity through authorized source management

**WBGT Explained:** Wet Bulb Globe Temperature is a composite temperature metric that accounts for heat, humidity, wind speed, sun angle, and cloud cover. It provides a more accurate measure of heat stress on the human body than simple temperature readings.

### 2. Heat Stress Duration (`heat-stress-duration.clar`)

This contract analyzes temporal patterns of heat exposure by tracking consecutive high-WBGT days and applying weighting based on night-time temperature minima.

**Key Functions:**
- Counts consecutive days above critical WBGT thresholds
- Applies severity weighting based on overnight temperature relief
- Calculates cumulative heat stress exposure
- Identifies dangerous prolonged heat events

**Why Duration Matters:** Extended heat waves are significantly more dangerous than single hot days because they prevent physiological recovery and compound heat stress effects.

### 3. Vulnerability Scaling (`vulnerability-scaling.clar`)

This contract adjusts risk assessments based on population demographics and infrastructure, recognizing that heat impacts vary dramatically across different communities.

**Key Functions:**
- Integrates age-based vulnerability indices
- Factors in air conditioning access rates
- Calculates population-weighted risk scores
- Provides location-specific risk multipliers

**Vulnerability Factors:** Elderly populations, young children, and communities with limited AC access face exponentially higher heat-related health risks.

### 4. Excess Heat Payouts (`excess-heat-payouts.clar`)

This contract determines and executes insurance payouts based on heat event severity and duration, integrating data from all other contracts.

**Key Functions:**
- Defines payout trigger conditions
- Implements tiered payout structures based on severity
- Calculates final payout amounts using vulnerability scaling
- Manages policy terms and coverage limits
- Executes automated payouts when conditions are met

## Use Cases

### Municipal Emergency Response
Cities can purchase coverage that automatically provides funds when extreme heat events occur, enabling rapid deployment of cooling centers, emergency services, and public health interventions.

### Utility Load Management
Electrical utilities can hedge against extreme demand surges during heat waves, receiving automated payouts to help manage grid stress and emergency power procurement.

### Public Health Departments
Health agencies can secure funding that triggers automatically during dangerous heat events, supporting vulnerable population outreach and medical response capacity.

## Technical Features

- **Transparent Data Sources:** All temperature and risk data is recorded on-chain for full auditability
- **Automated Execution:** No claims process required - payouts trigger automatically when conditions are met
- **Composite Risk Assessment:** Combines environmental data with demographic vulnerability for accurate risk pricing
- **Parametric Design:** Coverage based on objective measurements, eliminating disputes over loss assessment
- **Tiered Payouts:** Multiple severity levels provide appropriate compensation for varying heat event intensity

## Smart Contract Technology

Built on the Stacks blockchain using Clarity smart contracts, this system provides:

- **Decidability:** All contract behavior is predictable and verifiable
- **No Cross-Contract Calls:** Each contract operates independently for maximum reliability
- **Immutable Logic:** Once deployed, payout conditions cannot be altered
- **Transparent Operations:** All calculations and data are publicly auditable

## Getting Started

### Prerequisites

- Clarinet CLI installed
- Node.js and npm for testing
- Basic understanding of Clarity smart contract language

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd Heatwave-Mortality-Index-Cover

# Install dependencies
npm install

# Check contract syntax
clarinet check
```

### Running Tests

```bash
# Execute test suite
npm test
```

## Contract Deployment

Each contract should be deployed in the following order:

1. `wet-bulb-temperature-oracle.clar` - Data foundation
2. `heat-stress-duration.clar` - Duration analysis
3. `vulnerability-scaling.clar` - Risk adjustment
4. `excess-heat-payouts.clar` - Payout execution

## Configuration

Contract parameters can be adjusted for different geographic regions and risk profiles:

- **WBGT Thresholds:** Customize danger levels based on local climate adaptation
- **Vulnerability Indices:** Adjust for regional demographic characteristics
- **Payout Tiers:** Configure coverage amounts appropriate to local needs
- **Data Sources:** Designate authorized weather stations and data providers

## Security Considerations

- All data inputs require authorization from designated oracle accounts
- Payout logic is immutable once deployed
- Contract ownership functions are protected
- No external dependencies that could introduce vulnerabilities

## Contributing

Contributions are welcome! Please ensure all contracts pass `clarinet check` before submitting pull requests.

## License

This project is provided as-is for demonstration and development purposes.

## Support

For questions or issues, please open a GitHub issue or contact the development team.

---

**Disclaimer:** This smart contract system is designed for parametric insurance coverage based on environmental data. It does not replace traditional insurance and should be evaluated by legal and insurance professionals before production use.
