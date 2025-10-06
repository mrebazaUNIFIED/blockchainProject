require('dotenv').config();
const { enrollUser } = require('../utils/enrollUser');

const users = [
    { userId: 'admin-sunwest', mspId: 'SunwestMSP' },
    { userId: 'admin-fci', mspId: 'FCIMSP' },
    { userId: 'admin-goldman', mspId: 'GoldmanMSP' },
    { userId: 'mike-fci', mspId: 'FCIMSP' }, 
    { userId: 'alfredo-fci', mspId: 'FCIMSP' },
    // Agrega aquí los usuarios que crees
];

async function enrollAll() {
    console.log('Enrollando usuarios...\n');

    for (const user of users) {
        try {
            await enrollUser(user.userId, user.mspId);
        } catch (error) {
            console.error(`Error con ${user.userId}`);
        }
    }

    console.log('\n✓ Completado');
}

enrollAll();