const { Wallets } = require('fabric-network');
const fs = require('fs');
const path = require('path');

/**
 * Importa la identidad de un usuario específico
 * @param {string} org - Organización (Sunwest, FCI, Goldman)
 * @param {string} username - Nombre del usuario (sunwest, fci, mike, tim)
 * @param {string} walletId - ID con el que se guardará en la wallet
 */
async function importIdentity(org, username, walletId) {
  try {
    const orgPath = path.resolve(
      __dirname, 
      '..', 
      '..', 
      'fabric-network', 
      'organizations', 
      'peerOrganizations', 
      `${org.toLowerCase()}.usfci.network`
    );
    
    // Path al usuario específico (no Admin)
    const userMspPath = path.join(
      orgPath, 
      'users', 
      `${username}@${org.toLowerCase()}.usfci.network`, 
      'msp'
    );
    
    // Leer el certificado (buscar el archivo en signcerts)
    const certDir = path.join(userMspPath, 'signcerts');
    const certFiles = fs.readdirSync(certDir);
    const certPath = path.join(certDir, certFiles[0]);
    const certificate = fs.readFileSync(certPath, 'utf8');
    
    // Leer la clave privada (buscar el archivo en keystore)
    const keyDir = path.join(userMspPath, 'keystore');
    const keyFiles = fs.readdirSync(keyDir);
    const keyPath = path.join(keyDir, keyFiles[0]);
    const privateKey = fs.readFileSync(keyPath, 'utf8');
    
    const walletPath = path.join(__dirname, '../wallet');
    const wallet = await Wallets.newFileSystemWallet(walletPath);
    
    const identity = await wallet.get(walletId);
    if (identity) {
      console.log(`An identity for ${walletId} already exists in the wallet`);
      return;
    }
    
    const x509Identity = {
      credentials: { certificate, privateKey },
      mspId: `${org}MSP`,
      type: 'X.509'
    };
    
    await wallet.put(walletId, x509Identity);
    console.log(`Successfully imported identity for ${walletId} (${username}@${org.toLowerCase()}.usfci.network)`);
    
  } catch (error) {
    console.error(`Failed to import identity for ${walletId}: ${error}`);
    process.exit(1);
  }
}

async function main() {
  // Importar usuario de Sunwest
  await importIdentity('Sunwest', 'sunwest', 'sunwest');
  
  // Importar usuarios de FCI
  await importIdentity('FCI', 'fci', 'fci');
  await importIdentity('FCI', 'mike', 'mike');
  await importIdentity('FCI', 'tim', 'tim');
  
  // Opcional: Si aún necesitas los admins
  // await importIdentity('Sunwest', 'maria', 'admin-sunwest');
  // await importIdentity('FCI', 'carolina', 'admin-fci');
}

main();