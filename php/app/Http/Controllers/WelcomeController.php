<?php

namespace App\Http\Controllers;

use Inertia\Inertia;
use Inertia\Response;

class WelcomeController extends Controller
{
    public function show(): Response
    {
        return Inertia::render('Welcome', ['laravelVersion' => app()->version()]);
    }
}
