import React from "react";
import { useSystemInfo } from "../../../hooks/useApi";

interface CardDetailsSystemProps {
    title: string;
    value: string;
    backgroundColor?: string;
    borderColor?: string;
    textColor?: string;
    className?: string;
}

export const CardDetailsSystem: React.FC<CardDetailsSystemProps> = ({
    title,
    value,
    backgroundColor = "bg-[var(--negro)]",
    borderColor = "border-[var(--rojo)]",
    textColor = "text-white",
    className = "",
}) => {
    return (
        <div
            className={`w-full max-w-sm p-6 rounded-lg ${backgroundColor} ${borderColor} ${textColor} border-2 shadow-lg ${className}`}
        >
            <h3 className="text-lg font-semibold mb-2">{title}</h3>
            <p className="text-3xl font-bold">{value}</p>
        </div>
    );
};

export const Description = () => {
    const {
        data: system,
        isLoading,
        error,
        refetch,
    } = useSystemInfo();

    if (isLoading) {
        return (
            <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6">
                {[...Array(4)].map((_, index) => (
                    <div
                        key={index}
                        className="w-full max-w-sm p-6 rounded-lg bg-gray-200 animate-pulse border-2 border-gray-300 shadow-lg"
                    >
                        <div className="h-6 bg-gray-300 rounded w-3/4 mb-4"></div>
                        <div className="h-12 bg-gray-300 rounded w-1/2"></div>
                    </div>
                ))}
            </div>
        );
    }

    if (error || !system) {
        return (
            <div className="w-full p-6 text-center">
                <p className="text-red-600 mb-4">
                    {error?.message || "No system info available."}
                </p>
                <button
                    onClick={() => refetch()}
                    className="bg-[var(--rojo)] text-white py-2 px-4 rounded-lg font-semibold hover:bg-[var(--rojo-oscuro)] transition-colors"
                >
                    Retry
                </button>
            </div>
        );
    }

    return (
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6">
            {/* Card 1: Total Token */}
            <CardDetailsSystem
                title="Total Token"
                value={`${system.totalSupply} ${system.tokenSymbol}`}
                backgroundColor="bg-[var(--negro-light)]"
                borderColor="border-[var(--blanco)]"
            />

            {/* Card 2: Token Symbol */}
            <CardDetailsSystem
                title="Token Symbol"
                value={system.tokenSymbol}
                backgroundColor="bg-[var(--rojizo)]"
                borderColor="border-[var(--blanco)]"
            />

            {/* Card 3: Reserve Bank */}
            <CardDetailsSystem
                title="Reserve Bank"
                value={system.reserveBank}
                backgroundColor="bg-[var(--rojo-oscuro)]"
                borderColor="border-[var(--blanco)]"
            />

            {/* Card 4: Max Transaction Amount */}
            <CardDetailsSystem
                title="Max Transaction Amount"
                value={`${system.maxTransactionAmount.toLocaleString()} ${system.tokenSymbol}`}
                backgroundColor="bg-[var(--gris-oscuro)]"
                borderColor="border-[var(--gris)]"
                textColor="text-[var(--negro)]"
            />
        </div>
    );
};
