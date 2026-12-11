<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;

/**
 * Read-only details for an indexed Chinese university.
 * Accept both local numeric ID and OpenAlex institution I... identifiers.
 */
class UniversityDiscoveryController extends Controller
{
    public function show(string $id): JsonResponse
    {
        $id = trim($id);
        if (!preg_match('/^(?:[0-9]+|I[0-9]+)$/', $id)) {
            return response()->json(['success' => false, 'message' => 'Invalid university ID.'], 422);
        }
        $lookupColumn = preg_match('/^I[0-9]+$/', $id) ? 'openalex_id' : 'id';
        $university = DB::table('scholar_universities')
            ->where($lookupColumn, $id)
            ->where('country_code', 'CN')
            ->where('institution_type', 'education')
            ->first();

        if ($university === null) {
            return response()->json([
                'success' => false,
                'message' => 'University not found.',
            ], 404);
        }

        $topics = json_decode((string) ($university->research_topics ?? '[]'), true);
        $topics = is_array($topics) ? array_values(array_filter($topics, 'is_array')) : [];

        usort($topics, static fn (array $a, array $b): int =>
            ((int) ($b['count'] ?? 0)) <=> ((int) ($a['count'] ?? 0))
        );

        $fields = [];
        foreach ($topics as $topic) {
            $field = trim((string) ($topic['field'] ?? ''));
            if ($field !== '') {
                $fields[mb_strtolower($field)] = $field;
            }
        }

        return response()->json([
            'success' => true,
            'message' => 'University details retrieved successfully.',
            'data' => [
                'university' => [
                    'id' => (int) $university->id,
                    'openalex_id' => $university->openalex_id,
                    'name' => $university->name,
                    'country_code' => $university->country_code,
                    'city' => $university->city,
                    'region' => $university->region,
                    'homepage_url' => $university->homepage_url,
                    'works_count' => (int) ($university->works_count ?? 0),
                    'cited_by_count' => (int) ($university->cited_by_count ?? 0),
                    'academic_fields' => array_values($fields),
                    'research_topics' => array_slice($topics, 0, 25),
                    'research_topics_total' => count($topics),
                    'last_synced_at' => $university->last_synced_at,
                    'program_verified' => false,
                    'supervisor_verified' => false,
                ],
            ],
        ]);
    }
}
