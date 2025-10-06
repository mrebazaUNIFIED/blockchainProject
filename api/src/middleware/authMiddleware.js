const jwt = require('jsonwebtoken');

module.exports = (req, res, next) => {
  const token = req.header('Authorization')?.replace('Bearer ', '');
  if (!token) {
    return res.status(401).json({ error: 'No token provided' });
  }
  try {
    const decoded = jwt.verify(token, process.env.JWT_SECRET);
    req.userId = decoded.userId; // e.g., 'admin-sunwest'
    req.mspId = decoded.mspId; // e.g., 'SunwestMSP'
    req.role = decoded.role; // e.g., 'sunwest' or 'fci'
    next();
  } catch (error) {
    res.status(401).json({ error: 'Invalid token' });
  }
};