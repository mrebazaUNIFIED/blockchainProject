import { useState, useEffect } from 'react';
import { jwtDecode } from 'jwt-decode';
import type { User, JwtPayload } from '../types';
import { login } from '../services/api';
import { toast } from 'react-toastify';

export const useAuth = () => {
  const [user, setUser] = useState<User | null>(null);
  const [loading, setLoading] = useState(true);

  const checkTokenExpiration = (token: string): boolean => {
    try {
      const decoded = jwtDecode<JwtPayload>(token);
      const currentTime = Math.floor(Date.now() / 1000); // Current time in seconds
      if (decoded.exp && decoded.exp < currentTime) {
        toast.error('Sesión expirada. Por favor, inicia sesión nuevamente.');
        localStorage.removeItem('token');
        setUser(null);
        return false;
      }
      return true;
    } catch (error) {
      console.error('Token inválido:', error);
      localStorage.removeItem('token');
      setUser(null);
      return false;
    }
  };

  useEffect(() => {
    const token = localStorage.getItem('token');
    if (token && checkTokenExpiration(token)) {
      const decoded = jwtDecode<JwtPayload>(token);
      setUser({ userId: decoded.userId, mspId: decoded.mspId, role: decoded.role, displayName: decoded.displayName });
    }
    setLoading(false);
  }, []);

  useEffect(() => {
    // Verificar expiración del token cada 60 segundos
    const interval = setInterval(() => {
      const token = localStorage.getItem('token');
      if (token && !checkTokenExpiration(token)) {
        window.location.href = '/login'; // Redirigir a login
      }
    }, 60 * 1000); // Revisar cada minuto

    return () => clearInterval(interval); // Limpiar al desmontar
  }, []);

  const signIn = async (userId: string, password: string) => {
    try {
      const { token } = await login(userId, password);
      localStorage.setItem('token', token);
      const decoded = jwtDecode<JwtPayload>(token);
      setUser({ userId: decoded.userId, mspId: decoded.mspId, role: decoded.role, displayName: decoded.displayName });
      return true;
    } catch (error) {
      console.error('Inicio de sesión fallido:', error);
      return false;
    }
  };

  const signOut = () => {
    localStorage.removeItem('token');
    setUser(null);
    toast.info('Sesión cerrada correctamente');
  };

  return { user, loading, signIn, signOut };
};