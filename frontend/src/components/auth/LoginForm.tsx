import { useState } from "react";
import { useNavigate } from "react-router-dom";
import { useAuth } from "../../hooks/useAuth";
import { Input } from "../common/Input";
import { Button } from "../common/Button";
import { toast } from "react-toastify";
import { FiUser, FiLock } from "react-icons/fi";
import { FaCoins } from "react-icons/fa";

interface LoginFormProps {
  onSuccess: () => void;
}

export const LoginForm: React.FC<LoginFormProps> = ({ onSuccess }) => {
  const [userId, setUserId] = useState("");
  const [password, setPassword] = useState("");
  const { signIn } = useAuth();
  const navigate = useNavigate();

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    const success = await signIn(userId, password);
    if (success) {
      toast.success("Login successful!");
      onSuccess();
      navigate("/dashboard");
    } else {
      toast.error("Login failed. Please check your credentials.");
    }
  };

  return (
    <form onSubmit={handleSubmit} className="space-y-6">
      <Input
        label="User ID"
        value={userId}
        onChange={(e) => setUserId(e.target.value)}
        placeholder="e.g., admin-sunwest"
        icon={<FiUser />}
      />
      <Input
        label="Password"
        type="password"
        value={password}
        onChange={(e) => setPassword(e.target.value)}
        placeholder="Enter your password"
        icon={<FiLock />}
      />
      <Button
        type="submit"
        className="
          w-full bg-gradient-to-r from-red-600 to-red-700 
          text-white font-semibold py-2.5 rounded-lg shadow-md 
          hover:from-red-800 hover:to-red-700 
          transition-all duration-200 cursor-pointer flex items-center justify-center gap-2
        "
      >
        <FaCoins className="text-lg" />
        Login
      </Button>
    </form>
  );
};