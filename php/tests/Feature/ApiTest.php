<?php

namespace Tests\Feature;

use Tests\TestCase;

class ApiTest extends TestCase
{
    public function test_the_api_reports_laravels_version(): void
    {
        $this->get('/api/version')
            ->assertOk()
            ->assertExactJson(['laravel' => app()->version()]);
    }
}
