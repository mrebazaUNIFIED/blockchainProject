import { RiMoneyDollarCircleLine } from "react-icons/ri";
import usfciIcon from "../../../assets/usfci.svg";
import { LoadingOverlay } from '@mantine/core';
import { useState } from "react";
import { toast } from "react-toastify";
import { useMyWalletAddress, useSystemInfo, useBurnTokens } from "../../../hooks/useApi";

interface BurnFormData {
    amount: string;
    burnReason: string;
}

export const BurnToken = () => {
    const [formData, setFormData] = useState<BurnFormData>({
        amount: '',
        burnReason: ''
    });

    // React Query hooks
    const { data: walletData, isLoading: isLoadingWallet } = useMyWalletAddress();
    const { data: system, isLoading: isLoadingSystem } = useSystemInfo();
    const { mutate: burn, isPending: isBurning } = useBurnTokens();

    const isLoading = isLoadingWallet || isLoadingSystem || isBurning;

    const handleInputChange = (e: React.ChangeEvent<HTMLInputElement | HTMLTextAreaElement>) => {
        const { name, value } = e.target;
        setFormData(prev => ({ ...prev, [name]: value }));
    };

    const handleBurn = async () => {
        if (!walletData?.walletAddress || !formData.amount) {
            toast.error('Please fill in all required fields.');
            return;
        }

        const amount = parseFloat(formData.amount);

        if (amount <= 0) {
            toast.error('Amount must be a positive number.');
            return;
        }

        if (system && amount > parseFloat(system.totalSupply)) {
            toast.error(`Amount exceeds available tokens. Maximum: ${system.totalSupply}`);
            return;
        }

        burn(
            { amount: formData.amount, burnReason: formData.burnReason },
            {
                onSuccess: () => {
                    toast.success('Tokens burned successfully!');
                    setFormData({ amount: '', burnReason: 'redemption' });
                },
                onError: (error: any) => {
                    toast.error(`Burn failed: ${error.response?.data?.error || error.message}`);
                    console.error('Burn error:', error);
                }
            }
        );
    };

    const equivalentUSD = parseFloat(formData.amount) > 0 ? formData.amount : '';

    return (
        <div className="w-full py-12 px-4 flex flex-col items-center space-y-5 relative">
            <LoadingOverlay visible={isLoading} overlayProps={{ radius: 'sm', blur: 2 }} />

            {/* Title */}
            <div className="max-w-2xl text-center space-y-10">
                <h2 className="text-2xl font-bold text-gray-800">Redeem $USFCI for USD</h2>
                <p className="mt-3 text-gray-600 text-base">
                    Convert your{" "}
                    <span className="font-semibold">$USFCI</span> tokens back to US dollars (USD).
                    Your tokens will be burned and USD will be released from reserves held at Sunwest Bank.
                    Enjoy secure and transparent redemption.
                </p>

                <h2 className="text-2xl font-bold text-gray-800">
                    Current tokens: {system?.totalSupply || '0'}
                </h2>
            </div>

            {/* Conversion Card */}
            <div className="flex items-center justify-center w-full max-w-3xl">
                <div className="p-8 flex items-center gap-12 w-full">
                    {/* Left Input */}
                    <div className="flex flex-col items-center flex-1">
                        <img src={usfciIcon} alt="$USFCI" className="w-16 h-16 mb-3" />
                        <div className="flex items-center justify-between w-full border-b-2 border-gray-200 pb-2">
                            <input
                                type="number"
                                name="amount"
                                value={formData.amount}
                                onChange={handleInputChange}
                                placeholder="Enter $USFCI amount"
                                step="0.01"
                                max={system?.totalSupply || undefined}
                                className="w-full text-xl font-semibold text-center text-gray-800 focus:outline-none focus:ring-0 bg-transparent"
                                disabled={isLoading}
                            />
                            <span className="text-sm text-gray-500">$USFCI</span>
                        </div>
                        {formData.amount && system && parseFloat(formData.amount) > parseFloat(system.totalSupply) && (
                            <p className="text-red-500 text-xs mt-1">Exceeds available tokens</p>
                        )}
                    </div>

                    {/* Arrow */}
                    <div className="text-gray-400 text-3xl">→</div>

                    {/* Right Output */}
                    <div className="flex flex-col items-center flex-1">
                        <RiMoneyDollarCircleLine className="w-16 h-16 mb-3 text-red-600" />
                        <div className="flex items-center justify-between w-full border-b-2 border-gray-200 pb-2">
                            <span className="text-xl font-semibold text-gray-800">{equivalentUSD}</span>
                            <span className="text-sm text-gray-500">USD</span>
                        </div>
                    </div>
                </div>
            </div>

            {/* Burn Reason Input */}
            <div className="w-full max-w-3xl">
                <label className="block text-sm font-medium text-gray-700 mb-2">
                    Burn Reason (optional)
                </label>
                <textarea
                    name="burnReason"
                    value={formData.burnReason}
                    onChange={handleInputChange}
                    placeholder="Enter reason for burning tokens (default: redemption)"
                    rows={3}
                    className="w-full border border-gray-300 rounded-md px-3 py-2 focus:outline-none focus:ring-2 focus:ring-red-600 focus:border-transparent resize-none disabled:bg-gray-100"
                    disabled={isLoading}
                />
            </div>

            <div className="flex items-center justify-center">
                <button
                    onClick={handleBurn}
                    disabled={!walletData?.walletAddress || isLoading}
                    className="bg-red-600 cursor-pointer text-white py-3 px-8 rounded-lg font-semibold hover:bg-red-700 focus:outline-none focus:ring-2 focus:ring-red-500 focus:ring-offset-2 disabled:opacity-50 disabled:cursor-not-allowed transition-colors"
                >
                    Burn & Redeem
                </button>
            </div>
        </div>
    );
};