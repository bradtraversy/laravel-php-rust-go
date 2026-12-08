<?php

namespace Tests\Feature;

use Tests\TestCase;

class WelcomeTest extends TestCase
{
    public function test_the_welcome_page_renders(): void
    {
        $this->get('/')->assertOk();
    }
}
