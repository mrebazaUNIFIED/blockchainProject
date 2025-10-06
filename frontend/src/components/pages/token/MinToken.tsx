import { RiMoneyDollarCircleLine } from "react-icons/ri";
import usfciIcon from "../../../assets/usfci.svg";
import { LoadingOverlay } from '@mantine/core';
import { useState } from "react";
import { toast } from "react-toastify";
import { useMyWalletAddress, useSystemInfo, useMintTokens } from "../../../hooks/useApi";

interface MintFormData {
    amount: string;
    reserveProof: string;
}

export const MinToken = () => {
    const [formData, setFormData] = useState<MintFormData>({
        amount: '',
        reserveProof: ''
    });

    // React Query hooks
    const { data: walletData, isLoading: isLoadingWallet } = useMyWalletAddress();
    const { data: system, isLoading: isLoadingSystem } = useSystemInfo();
    const { mutate: mint, isPending: isMinting } = useMintTokens();

    const isLoading = isLoadingWallet || isLoadingSystem || isMinting;

    const handleInputChange = (e: React.ChangeEvent<HTMLInputElement | HTMLTextAreaElement>) => {
        const { name, value } = e.target;
        setFormData(prev => ({ ...prev, [name]: value }));
    };

    const handleConvert = async () => {
        if (!walletData?.walletAddress || !formData.amount || !formData.reserveProof) {
            toast.error('Please fill in all fields: amount and reserve proof.');
            return;
        }

        if (parseFloat(formData.amount) <= 0) {
            toast.error('Amount must be a positive number.');
            return;
        }

        mint(
            {
                walletAddress: walletData.walletAddress,
                amount: formData.amount,
                reserveProof: formData.reserveProof
            },
            {
                onSuccess: () => {
                    toast.success('Tokens minted successfully!');
                    setFormData({ amount: '', reserveProof: '' });
                },
                onError: (error: any) => {
                    toast.error(`Mint failed: ${error.response?.data?.error || error.message}`);
                    console.error('Mint error:', error);
                }
            }
        );
    };

    const equivalentUSFCI = parseFloat(formData.amount) > 0 ? formData.amount : '';

    return (
        <div className="w-full py-12 px-4 flex flex-col items-center space-y-5 relative">
            <LoadingOverlay visible={isLoading} overlayProps={{ radius: 'sm', blur: 2 }} />

            {/* Title */}
            <div className="max-w-2xl text-center space-y-10">
                <h2 className="text-2xl font-bold text-gray-800">Convert USD to $USFCI</h2>
                <p className="mt-3 text-gray-600 text-base">
                    Instantly exchange your US dollars (USD) for{" "}
                    <span className="font-semibold">$USFCI</span>, a stablecoin backed 1:1 by reserves held at Sunwest Bank.
                    Enjoy speed, transparency, and security in every transaction.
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
                        <RiMoneyDollarCircleLine className="w-16 h-16 mb-3 text-green-600" />
                        <div className="flex items-center justify-between w-full border-b-2 border-gray-200 pb-2">
                            <input
                                type="number"
                                name="amount"
                                value={formData.amount}
                                onChange={handleInputChange}
                                placeholder="Enter USD amount"
                                step="0.01"
                                className="w-full text-xl font-semibold text-center text-gray-800 focus:outline-none focus:ring-0 bg-transparent"
                                disabled={isLoading}
                            />
                            <span className="text-sm text-gray-500">USD</span>
                        </div>
                    </div>

                    {/* Arrow */}
                    <div className="text-gray-400 text-3xl">→</div>

                    {/* Right Output */}
                    <div className="flex flex-col items-center flex-1">
                        <img src={usfciIcon} alt="$USFCI" className="w-16 h-16 mb-3" />
                        <div className="flex items-center justify-between w-full border-b-2 border-gray-200 pb-2">
                            <span className="text-xl font-semibold text-gray-800">{equivalentUSFCI}</span>
                            <span className="text-sm text-gray-500">$USFCI</span>
                        </div>
                    </div>
                </div>
            </div>

            {/* Reserve Proof Input */}
            <div className="w-full max-w-3xl">
                <label className="block text-sm font-medium text-gray-700 mb-2">
                    Reserve Proof (e.g., transaction hash or proof document reference)
                </label>
                <textarea
                    name="reserveProof"
                    value={formData.reserveProof}
                    onChange={handleInputChange}
                    placeholder="Enter reserve proof for this mint"
                    rows={3}
                    className="w-full border border-gray-300 rounded-md px-3 py-2 focus:outline-none focus:ring-2 focus:ring-green-600 focus:border-transparent resize-none disabled:bg-gray-100"
                    disabled={isLoading}
                />
            </div>

            <div className="flex items-center justify-center">
                <button
                    onClick={handleConvert}
                    disabled={!walletData?.walletAddress || isLoading}
                    className="bg-green-600 cursor-pointer text-white py-3 px-8 rounded-lg font-semibold hover:bg-green-700 focus:outline-none focus:ring-2 focus:ring-green-500 focus:ring-offset-2 disabled:opacity-50 disabled:cursor-not-allowed transition-colors"
                >
                    Convert
                </button>
            </div>
        </div>
    );
};