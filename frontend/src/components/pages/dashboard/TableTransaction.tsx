import { useState, useMemo } from "react";
import { toast } from "react-toastify";
import { Pagination, Skeleton } from "@mantine/core";
import { RiEyeLine } from "react-icons/ri";
import { useAllTransactions } from "../../../hooks/useApi";
import { ModalTransfer } from "./ModalTransfer";
import type { RawTransaction } from "../../../types";

export const TableTransaction = () => {
    const { data, isLoading, error, refetch, isFetching } = useAllTransactions();

    const [currentPage, setCurrentPage] = useState(1);
    const [searchTerm, setSearchTerm] = useState("");
    const [opened, setOpened] = useState(false);
    const [selectedTransaction, setSelectedTransaction] = useState<RawTransaction | null>(null);

    const itemsPerPage = 10;

    // 🔹 Ordenar datos
    const sortedData = useMemo(() => {
        if (!data) return [];
        const validData = data.filter(item => item && item.Record && item.Record.timestamp);
        return [...validData].sort(
            (a, b) =>
                new Date(b.Record.timestamp).getTime() -
                new Date(a.Record.timestamp).getTime()
        );
    }, [data]);

    // 🔹 Filtrar
    const filteredData = useMemo(() => {
        const searchLower = searchTerm.toLowerCase();
        return sortedData.filter(item =>
            item.Record.recipientAddress.toLowerCase().includes(searchLower) ||
            item.Record.senderAddress.toLowerCase().includes(searchLower) ||
            (item.Record.metadata && item.Record.metadata.toLowerCase().includes(searchLower)) ||
            item.Record.amount.includes(searchTerm) ||
            new Date(item.Record.timestamp).toLocaleString().toLowerCase().includes(searchLower)
        );
    }, [sortedData, searchTerm]);

    const totalPages = Math.ceil(filteredData.length / itemsPerPage);
    const currentData = filteredData.slice((currentPage - 1) * itemsPerPage, currentPage * itemsPerPage);

    useMemo(() => setCurrentPage(1), [searchTerm, sortedData.length]);

    const openModal = (transaction: RawTransaction) => {
        setSelectedTransaction(transaction);
        setOpened(true);
    };

    const closeModal = () => {
        setOpened(false);
        setSelectedTransaction(null);
    };

    // =======================
    // ESTADOS
    // =======================
    if (isLoading || isFetching) {
        return (
            <div className="w-full py-8 px-4">
                {/* aquí va tu skeleton (sin cambios) */}
            </div>
        );
    }

    if (error || sortedData.length === 0) {
        toast.error(error instanceof Error ? error.message : "No transactions found");
        return (
            <div className="w-full py-12 px-4 flex flex-col items-center justify-center">
                <p className="text-red-600 mb-4">
                    {error instanceof Error ? error.message : "No transactions found."}
                </p>
                <button
                    onClick={() => refetch()}
                    className="bg-[var(--rojo)] text-white py-2 px-6 rounded-lg font-semibold hover:bg-[var(--rojo-oscuro)] transition-colors"
                >
                    Retry
                </button>
            </div>
        );
    }

    // =======================
    // RENDER PRINCIPAL
    // =======================
    return (
        <div className="w-full mt-10">
            <div className="w-full py-8 px-4 mx-auto bg-white rounded-lg ">
                {/* Header */}
                <div className="mb-6">
                    <h2 className="text-3xl font-bold text-[var(--rojo)] mb-2">All Transaction History</h2>
                    <p className="text-[var(--gris-oscuro)]">View all USFCI transfers.</p>
                </div>

                {/* Search and Total */}
                <div className="my-6 p-4 bg-gray-50 rounded-lg flex justify-between items-center">
                    <p className="text-sm text-gray-600 font-semibold">
                        Total transactions:{" "}
                        <span className="font-semibold text-[var(--rojo)]">{sortedData.length}</span>
                        {searchTerm && ` | Showing ${filteredData.length} results`}
                    </p>
                    <input
                        type="text"
                        placeholder="Search transactions..."
                        value={searchTerm}
                        onChange={(e) => setSearchTerm(e.target.value)}
                        className="px-4 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-[var(--rojo)] w-64"
                    />
                </div>

                {/* Table */}
                <div className="bg-white shadow-lg rounded-lg overflow-hidden">
                    <div className="overflow-auto max-h-96">
                        <table className="min-w-full divide-y divide-gray-200">
                            <thead className="bg-gray-50">
                                <tr>
                                    <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">N°</th>
                                    <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Sender</th>
                                    <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Amount (USFCI)</th>
                                    <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Recipient</th>
                                    <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Description</th>
                                    <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Date and time</th>
                                    <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Actions</th>
                                </tr>
                            </thead>
                            <tbody className="bg-white divide-y divide-gray-200">
                                {currentData.map((item, index) => {
                                    const rowNumber = (currentPage - 1) * itemsPerPage + index + 1;
                                    return (
                                        <tr key={item.Key || index} className="hover:bg-gray-50 transition-colors">
                                            <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-900 font-semibold">{rowNumber}</td>
                                            <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-900">
                                                <span className="font-mono max-w-xs truncate block" title={item.Record.senderAddress}>
                                                    {item.Record.senderAddress}
                                                </span>
                                            </td>
                                            <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-900 font-semibold">
                                                {parseFloat(item.Record.amount).toLocaleString()}
                                            </td>
                                            <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-900">
                                                <span className="font-mono max-w-xs truncate block" title={item.Record.recipientAddress}>
                                                    {item.Record.recipientAddress}
                                                </span>
                                            </td>
                                            <td className="px-6 py-4 text-sm text-gray-900">
                                                <span className="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium bg-green-100 text-green-800">
                                                    {item.Record.metadata || "N/A"}
                                                </span>
                                            </td>
                                            <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">
                                                {new Date(item.Record.timestamp).toLocaleString()}
                                            </td>
                                            <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-900">
                                                <button
                                                    onClick={() => openModal(item)}
                                                    className="cursor-pointer text-[var(--rojo)] hover:text-[var(--rojo-oscuro)] transition-colors p-1 rounded hover:bg-gray-100"
                                                    title="View details"
                                                >
                                                    <RiEyeLine className="w-5 h-5" />
                                                </button>
                                            </td>
                                        </tr>
                                    );
                                })}
                            </tbody>
                        </table>
                    </div>
                </div>

                {/* Pagination */}
                {totalPages > 1 && (
                    <div className="mt-6 flex justify-center">
                        <Pagination
                            total={totalPages}
                            value={currentPage}
                            onChange={setCurrentPage}
                            color="red"
                            size="sm"
                        />
                    </div>
                )}

                {/* Modal */}
                <ModalTransfer opened={opened} onClose={closeModal} transaction={selectedTransaction} />
            </div>
        </div>
    );
};
