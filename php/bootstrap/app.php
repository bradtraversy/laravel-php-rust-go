<?php

use App\Http\Middleware\HandleInertiaRequests;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Middleware\AddLinkHeadersForPreloadedAssets;
use Illuminate\Http\Request;
use Inertia\Inertia;
use Symfony\Component\HttpFoundation\Response;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        // Behind a TLS proxy on a Docker network, so redirects keep the browser's https.
        $middleware->trustProxies(at: ['10.0.0.0/8', '172.16.0.0/12']);

        $middleware->web(append: [
            HandleInertiaRequests::class,
            AddLinkHeadersForPreloadedAssets::class,
        ]);

        $middleware->redirectGuestsTo('/login');
        $middleware->redirectUsersTo('/chirps');
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        $exceptions->shouldRenderJsonWhen(
            fn (Request $request) => $request->is('api/*') || $request->expectsJson(),
        );

        $exceptions->respond(function (Response $response, Throwable $exception, Request $request) {
            $status = $response->getStatusCode();

            // Keep Laravel's debug page for server errors while developing.
            if ($status < 400 || $request->is('api/*') || ($status >= 500 && config('app.debug'))) {
                return $response;
            }

            // Like Laravel's error views, only a 403 shows its own message; others can name models.
            $message = match (true) {
                $status === 403 && $exception->getMessage() !== '' => $exception->getMessage(),
                $status === 419 => 'Page Expired',
                $status === 500 => 'Server Error',
                default => Response::$statusTexts[$status] ?? 'Error',
            };

            return Inertia::render('Error', ['error' => ['status' => $status, 'message' => $message]])
                ->toResponse($request)
                ->setStatusCode($status);
        });
    })->create();
