import { Form, Head, router, usePage } from '@inertiajs/react';
import { useState } from 'react';

import AppLayout from '../../layouts/AppLayout';
import type { SharedProps } from '../../types';

interface Chirp {
    id: number;
    message: string;
    created_at: string;
    updated_at: string;
    author: { id: number; name: string };
}

const MAX_LENGTH = 255;

export default function Index({ chirps }: { chirps: Chirp[] }) {
    return (
        <AppLayout>
            <Head title="Chirps" />

            <NewChirpForm />

            <ul className="mt-6 divide-y divide-stone-200 rounded-xl border border-stone-200 bg-white shadow-sm">
                {chirps.length === 0 && (
                    <li className="p-6 text-center text-stone-500">No chirps yet. Be the first!</li>
                )}
                {chirps.map((chirp) => (
                    <ChirpItem key={chirp.id} chirp={chirp} />
                ))}
            </ul>
        </AppLayout>
    );
}

function NewChirpForm() {
    const [length, setLength] = useState(0);

    return (
        <Form
            action="/chirps"
            method="post"
            resetOnSuccess
            onSuccess={() => setLength(0)}
            className="rounded-xl border border-stone-200 bg-white p-4 shadow-sm"
        >
            {({ errors, processing }) => (
                <>
                    <textarea
                        name="message"
                        rows={3}
                        placeholder="What's on your mind?"
                        onChange={(event) => setLength(event.target.value.length)}
                        className="w-full resize-none rounded-md border border-stone-300 px-3 py-2 outline-none focus:border-[#F53003] focus:ring-2 focus:ring-[#F53003]/20"
                    />
                    {errors.message && <p className="mt-1 text-sm text-red-600">{errors.message}</p>}

                    <div className="mt-3 flex items-center justify-between">
                        <span className={`text-xs ${length > MAX_LENGTH ? 'text-red-600' : 'text-stone-400'}`}>
                            {length}/{MAX_LENGTH}
                        </span>
                        <button
                            disabled={processing}
                            className="rounded-md bg-[#F53003] px-4 py-2 text-sm font-medium text-white hover:bg-[#d92a02] disabled:opacity-50"
                        >
                            Chirp
                        </button>
                    </div>
                </>
            )}
        </Form>
    );
}

function ChirpItem({ chirp }: { chirp: Chirp }) {
    const { user } = usePage<SharedProps>().props;
    const [editing, setEditing] = useState(false);
    const isOwn = user?.id === chirp.author.id;
    const edited = chirp.updated_at !== chirp.created_at;

    function destroy() {
        if (confirm('Delete this chirp?')) {
            router.delete(`/chirps/${chirp.id}`, { preserveScroll: true });
        }
    }

    return (
        <li className="flex gap-3 p-4">
            <div className="grid size-9 shrink-0 place-items-center rounded-full bg-stone-200 text-sm font-semibold text-stone-600">
                {chirp.author.name.charAt(0).toUpperCase()}
            </div>

            <div className="min-w-0 flex-1">
                <div className="flex items-baseline justify-between gap-2">
                    <div className="text-sm">
                        <span className="font-semibold">{chirp.author.name}</span>
                        <span className="ml-2 text-stone-400" title={new Date(chirp.created_at).toLocaleString()}>
                            {timeAgo(chirp.created_at)}
                            {edited && ' · edited'}
                        </span>
                    </div>

                    {isOwn && !editing && (
                        <div className="flex gap-1 text-xs">
                            <button
                                onClick={() => setEditing(true)}
                                className="rounded px-2 py-1 text-stone-500 hover:bg-stone-100"
                            >
                                Edit
                            </button>
                            <button
                                onClick={destroy}
                                className="rounded px-2 py-1 text-stone-500 hover:bg-red-50 hover:text-red-600"
                            >
                                Delete
                            </button>
                        </div>
                    )}
                </div>

                {editing ? (
                    <Form
                        action={`/chirps/${chirp.id}`}
                        method="put"
                        options={{ preserveScroll: true }}
                        onSuccess={() => setEditing(false)}
                        className="mt-2"
                    >
                        {({ errors, processing }) => (
                            <>
                                <textarea
                                    name="message"
                                    defaultValue={chirp.message}
                                    rows={2}
                                    autoFocus
                                    className="w-full resize-none rounded-md border border-stone-300 px-3 py-2 outline-none focus:border-[#F53003] focus:ring-2 focus:ring-[#F53003]/20"
                                />
                                {errors.message && <p className="mt-1 text-sm text-red-600">{errors.message}</p>}
                                <div className="mt-2 flex gap-2">
                                    <button
                                        disabled={processing}
                                        className="rounded-md bg-stone-900 px-3 py-1.5 text-xs font-medium text-white hover:bg-stone-700 disabled:opacity-50"
                                    >
                                        Save
                                    </button>
                                    <button
                                        type="button"
                                        onClick={() => setEditing(false)}
                                        className="rounded-md px-3 py-1.5 text-xs text-stone-600 hover:bg-stone-100"
                                    >
                                        Cancel
                                    </button>
                                </div>
                            </>
                        )}
                    </Form>
                ) : (
                    <p className="mt-1 whitespace-pre-line break-words text-stone-800">{chirp.message}</p>
                )}
            </div>
        </li>
    );
}

function timeAgo(timestamp: string): string {
    const seconds = Math.round((new Date(timestamp).getTime() - Date.now()) / 1000);
    const format = new Intl.RelativeTimeFormat(undefined, { numeric: 'auto' });
    const units: [Intl.RelativeTimeFormatUnit, number][] = [
        ['day', 86400],
        ['hour', 3600],
        ['minute', 60],
    ];

    for (const [unit, size] of units) {
        if (Math.abs(seconds) >= size) return format.format(Math.round(seconds / size), unit);
    }

    return 'just now';
}
