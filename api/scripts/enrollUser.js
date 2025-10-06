const fs = require('fs');
const path = require('path');
const { Wallets } = require('fabric-network');

async function enrollUser(userId, mspId) {
  try {
    const walletPath = path.join(__dirname, '../wallet');
    const wallet = await Wallets.newFileSystemWallet(walletPath);

    const exists = await wallet.get(userId);
    if (exists) {
      console.log(`${userId} ya existe en wallet`);
      return;
    }

    // Determinar org
    let orgName;
    if (mspId === 'SunwestMSP') orgName = 'sunwest';
    else if (mspId === 'FCIMSP') orgName = 'fci';
    else if (mspId === 'GoldmanMSP') orgName = 'goldman';
    else throw new Error('MSP inválido');

    // Ruta a certificados (ajusta según tu estructura)
    const fabricRoot = path.resolve(__dirname, '../../fabric-network');
    const orgPath = path.join(fabricRoot, `organizations/peerOrganizations/${orgName}.usfci.network`);

    const certPath = path.join(
      orgPath,
      `users/${userId}@${orgName}.usfci.network/msp/signcerts/cert.pem`
    );

    const keyDir = path.join(
      orgPath,
      `users/${userId}@${orgName}.usfci.network/msp/keystore`
    );

    if (!fs.existsSync(certPath)) {
      throw new Error(`Certificado no encontrado: ${certPath}`);
    }

    const keyFiles = fs.readdirSync(keyDir);
    const keyPath = path.join(keyDir, keyFiles[0]);

    const cert = fs.readFileSync(certPath, 'utf8');
    const key = fs.readFileSync(keyPath, 'utf8');

    const identity = {
      credentials: {
        certificate: cert,
        privateKey: key
      },
      mspId: mspId,
      type: 'X.509'
    };

    await wallet.put(userId, identity);
    console.log(`✓ ${userId} enrollado exitosamente`);

  } catch (error) {
    console.error(`Error enrollando ${userId}:`, error.message);
    throw error;
  }
}

module.exports = { enrollUser };