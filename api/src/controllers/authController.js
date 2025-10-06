const jwt = require('jsonwebtoken');
const path = require('path');
const { Wallets } = require('fabric-network');

// Base de datos de usuarios con contraseñas
const USERS = {
  // Usuario de Sunwest
  'sunwest': {
    mspId: 'SunwestMSP',
    role: 'sunwest',
    displayName: 'Sunwest Bank',
    org: 'Sunwest',
    password: '$2y$10$jy9s3VmXd6lyT7Y6T4gYJO0TULRmTfRj072o.41j6NSubnhD2B8Ki'
  },
  // Usuarios de FCI
  'fci': {
    mspId: 'FCIMSP',
    role: 'fci',
    displayName: 'FCI Admin',
    org: 'FCI',
    password: '$2y$10$UnAUZUT0LzJqoYWNkA23U.wbioBzPOEp37LkNQfbtq3uxwzu6Hl32' 
  },
  'mike': {
    mspId: 'FCIMSP',
    role: 'fci',
    displayName: 'Mike FCI',
    org: 'FCI',
    password: '$2y$10$K5JULcodaNbMVHYjm7TqDeZMlciXsE.CmDeCoLS1nW.YKHfEt24SG' 
  },
  'tim': {
    mspId: 'FCIMSP',
    role: 'fci',
    displayName: 'Tim FCI',
    org: 'FCI',
    password: '$2y$10$zgHJv4F7PhDCX3y5RlBSaeT/YV7iMUbvAOzQBmTVnsIXWto4Io8xK'
  }
};

const login = async (req, res) => {
  const { userId, password } = req.body;

  try {
    // Validar entrada
    if (!userId || !password) {
      return res.status(400).json({ error: 'UserId and password are required' });
    }

    // Buscar usuario
    const user = USERS[userId];
    if (!user) {
      return res.status(401).json({ error: 'Invalid userId' });
    }

    // Verificar contraseña
    if (user.password !== password) {
      return res.status(401).json({ error: 'Invalid password' });
    }

    // Verificar que el usuario esté en la wallet
    const walletPath = process.env.FABRIC_WALLET_PATH || path.join(__dirname, '../wallet');
    const wallet = await Wallets.newFileSystemWallet(walletPath);
    const identity = await wallet.get(userId);

    if (!identity) {
      return res.status(500).json({
        error: `User '${userId}' not enrolled. Run importIdentity.js first.`
      });
    }

    // Generar JWT token
    const token = jwt.sign(
      { 
        userId, 
        mspId: user.mspId, 
        role: user.role,
        org: user.org,
        displayName: user.displayName
      },
      process.env.JWT_SECRET,
      { expiresIn: '8h' }
    );

    res.json({
      token,
      user: {
        userId,
        mspId: user.mspId,
        role: user.role,
        org: user.org,
        displayName: user.displayName
      }
    });

  } catch (error) {
    console.error('Login error:', error);
    res.status(500).json({ error: 'Authentication failed' });
  }
};

module.exports = { login, USERS };