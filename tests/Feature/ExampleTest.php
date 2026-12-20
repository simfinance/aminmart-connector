<?php

namespace Tests\\Feature;

use Tests\\TestCase;

class ExampleTest extends TestCase
{
    /**
     * The application redirects to the Aminmart database settings page.
     */
    public function test_the_application_redirects_to_database_settings(): void
    {
        $response = $this->get('/');

        $response->assertRedirect(route('aminmart.settings.database'));
    }
}
