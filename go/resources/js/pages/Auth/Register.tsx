import { Form, Head, Link } from '@inertiajs/react';

import Field from '../../components/Field';
import AppLayout from '../../layouts/AppLayout';

export default function Register() {
    return (
        <AppLayout>
            <Head title="Register" />

            <div className="mx-auto max-w-sm rounded-xl border border-stone-200 bg-white p-6 shadow-sm">
                <h1 className="mb-6 text-xl font-semibold">Create your account</h1>

                <Form
                    action="/register"
                    method="post"
                    resetOnSuccess={['password', 'password_confirmation']}
                    className="flex flex-col gap-4"
                >
                    {({ errors, processing }) => (
                        <>
                            <Field label="Name" name="name" autoComplete="name" autoFocus error={errors.name} />
                            <Field label="Email" name="email" type="email" autoComplete="email" error={errors.email} />
                            <Field
                                label="Password"
                                name="password"
                                type="password"
                                autoComplete="new-password"
                                error={errors.password}
                            />
                            <Field
                                label="Confirm password"
                                name="password_confirmation"
                                type="password"
                                autoComplete="new-password"
                                error={errors.password_confirmation}
                            />

                            <button
                                disabled={processing}
                                className="rounded-md bg-stone-900 px-4 py-2 text-sm font-medium text-white hover:bg-stone-700 disabled:opacity-50"
                            >
                                Register
                            </button>

                            <p className="text-center text-sm text-stone-500">
                                Already registered?{' '}
                                <Link href="/login" className="text-[#F53003] hover:underline">
                                    Log in
                                </Link>
                            </p>
                        </>
                    )}
                </Form>
            </div>
        </AppLayout>
    );
}
