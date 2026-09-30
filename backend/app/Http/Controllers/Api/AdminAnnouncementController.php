<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\AdminAnnouncementResource;
use App\Models\AdminAnnouncement;
use App\Services\AdminAnnouncementService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class AdminAnnouncementController extends Controller
{
    public function __construct(private readonly AdminAnnouncementService $announcements) {}

    public function index(Request $request)
    {
        $input = $request->validate([
            'page' => 'sometimes|integer|min:1',
            'per_page' => 'sometimes|integer|min:1|max:50',
            // Query-string booleans arrive as strings (for example "true").
            // Laravel's boolean rule only accepts 0/1, so explicitly support
            // both forms used by web and mobile clients.
            'include_deleted' => ['sometimes', Rule::in([0, 1, '0', '1', true, false, 'true', 'false'])],
        ]);

        $query = AdminAnnouncement::query()
            ->where('admin_id', $request->user()->id)
            ->withCount(['notifications' => fn ($query) => $query->withTrashed()]);
        if ($request->boolean('include_deleted')) {
            $query->withTrashed();
        }

        return AdminAnnouncementResource::collection(
            $query->latest('id')->paginate($input['per_page'] ?? 20)
        )->additional(['success' => true]);
    }

    public function store(Request $request)
    {
        $input = $this->validateInput($request);
        $announcement = DB::transaction(function () use ($request, $input) {
            $announcement = AdminAnnouncement::create([
                ...$input,
                'admin_id' => $request->user()->id,
            ]);
            $this->announcements->syncRecipients($announcement);

            return $announcement;
        });

        return (new AdminAnnouncementResource($announcement->loadCount('notifications')))
            ->response()
            ->setStatusCode(201);
    }

    public function update(Request $request, int $id)
    {
        $announcement = $this->ownedAnnouncement($request, $id);
        $input = $this->validateInput($request);
        DB::transaction(function () use ($announcement, $input) {
            $announcement->update($input);
            $this->announcements->syncRecipients($announcement);
        });

        return new AdminAnnouncementResource($announcement->refresh()->loadCount('notifications'));
    }

    public function destroy(Request $request, int $id)
    {
        $announcement = $this->ownedAnnouncement($request, $id);
        DB::transaction(function () use ($announcement) {
            $this->announcements->deleteRecipients($announcement);
            $announcement->delete();
        });

        return response()->json(['success' => true, 'message' => 'ลบประกาศแล้ว สามารถกู้คืนได้']);
    }

    public function restore(Request $request, int $id)
    {
        $announcement = $this->ownedAnnouncement($request, $id, true);
        DB::transaction(function () use ($announcement) {
            $announcement->restore();
            $this->announcements->syncRecipients($announcement);
        });

        return new AdminAnnouncementResource($announcement->refresh()->loadCount('notifications'));
    }

    private function ownedAnnouncement(Request $request, int $id, bool $withTrashed = false): AdminAnnouncement
    {
        $query = AdminAnnouncement::query()->where('admin_id', $request->user()->id);
        if ($withTrashed) {
            $query->withTrashed();
        }

        return $query->findOrFail($id);
    }

    private function validateInput(Request $request): array
    {
        return $request->validate([
            'target_role' => ['required', Rule::in(['member', 'vendor', 'all'])],
            'title' => 'required|string|max:150',
            'message' => 'required|string|max:2000',
        ]);
    }
}
