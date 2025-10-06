const { Gateway, Wallets } = require('fabric-network');
const fs = require('fs');
const path = require('path');

async function getContract(userId) {
  const walletPath = process.env.FABRIC_WALLET_PATH;
  const wallet = await Wallets.newFileSystemWallet(walletPath);
  const ccpPath = process.env.FABRIC_CONNECTION_PATH;
  const ccp = JSON.parse(fs.readFileSync(ccpPath, 'utf8'));
  const gateway = new Gateway();
  await gateway.connect(ccp, { wallet, identity: userId, discovery: { enabled: true, asLocalhost: true } });
  const network = await gateway.getNetwork('usfcichannel');
  const contract = network.getContract('usfci-stablecoin');
  return { contract, gateway };
}

module.exports = { getContract };