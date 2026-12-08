<?php

use Illuminate\Support\Facades\Route;

Route::get('/version', fn () => ['laravel' => app()->version()]);
