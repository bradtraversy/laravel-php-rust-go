import { Form, Head, Link } from '@inertiajs/react';

import Field from '../../components/Field';
import AppLayout from '../../layouts/AppLayout';

export default function Login() {
    return (
        <AppLayout>
            <Head title="Log in" />

            <div className="mx-auto max-w-sm rounded-xl border border-stone-200 bg-white p-6 shadow-sm">
                <h1 className="mb-6 text-xl font-semibold">Log in to Chirper</h1>

                <Form action="/login" method="post" resetOnSuccess={['password']} className="flex flex-col gap-4">
                    {({ errors, processing }) => (
                        <>
                            <Field
                                label="Email"
                                name="email"
                                type="email"
                                autoComplete="email"
                                autoFocus
                                error={errors.email}
                            />
                            <Field
                                label="Password"
                                name="password"
                                type="password"
                                autoComplete="current-password"
                                error={errors.password}
                            />

                            <label className="flex items-center gap-2 text-sm text-stone-600">
                                <input type="checkbox" name="remember" value="true" />
                                Remember me
                            </label>

                            <button
                                disabled={processing}
                                className="rounded-md bg-stone-900 px-4 py-2 text-sm font-medium text-white hover:bg-stone-700 disabled:opacity-50"
                            >
                                Log in
                            </button>

                            <p className="text-center text-sm text-stone-500">
                                No account?{' '}
                                <Link href="/register" className="text-[#F53003] hover:underline">
                                    Register
                                </Link>
                            </p>
                        </>
                    )}
                </Form>
            </div>
        </AppLayout>
    );
}
