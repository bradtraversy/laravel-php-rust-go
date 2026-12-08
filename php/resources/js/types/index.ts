export interface User {
    id: number;
    name: string;
    email: string;
}

export interface SharedProps {
    name: string;
    user: User | null;
    status: string | null;
    [key: string]: unknown;
}
