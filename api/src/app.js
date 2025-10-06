const express = require('express');
const path = require('path');
const cors = require('cors'); // Add CORS
require('dotenv').config({ path: path.join(__dirname, '../config/.env') });
const authRoutes = require('./routes/authRoutes');
const chaincodeRoutes = require('./routes/chaincodeRoutes');
const complianceRoutes = require('./routes/complianceRoutes');
const authMiddleware = require('./middleware/authMiddleware');

const app = express();

// Enable CORS for frontend origin
app.use(cors({
  origin: 'http://localhost:5173', // Allow requests from Vite's default port
  credentials: true
}));

app.use(express.json());

// Rutas públicas
app.use('/auth', authRoutes);

// Rutas protegidas
app.use('/chaincode', authMiddleware, chaincodeRoutes);
app.use('/compliance', authMiddleware, complianceRoutes);

// Manejo de errores
app.use((err, req, res, next) => {
  console.error(err.stack);
  res.status(500).json({ error: 'Internal server error' });
});

app.listen(process.env.PORT || 3000, () => {
  console.log(`API server listening on port ${process.env.PORT || 3000}`);
});