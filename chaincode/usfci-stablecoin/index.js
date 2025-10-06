/*
 * Copyright IBM Corp. All Rights Reserved.
 *
 * SPDX-License-Identifier: Apache-2.0
 */

'use strict';

const USFCIStablecoinContract = require('./lib/usfci-stablecoin-chaincode');

module.exports.USFCIStablecoinContract = USFCIStablecoinContract;
module.exports.contracts = [USFCIStablecoinContract];