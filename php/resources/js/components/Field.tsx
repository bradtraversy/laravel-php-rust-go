import type { InputHTMLAttributes } from 'react';

interface Props extends InputHTMLAttributes<HTMLInputElement> {
    label: string;
    name: string;
    error?: string;
}

export default function Field({ label, name, error, ...input }: Props) {
    return (
        <label className="flex flex-col gap-1.5 text-sm">
            <span className="font-medium text-stone-700">{label}</span>
            <input
                name={name}
                className="rounded-md border border-stone-300 bg-white px-3 py-2 outline-none focus:border-[#F53003] focus:ring-2 focus:ring-[#F53003]/20"
                {...input}
            />
            {error && <span className="text-red-600">{error}</span>}
        </label>
    );
}
