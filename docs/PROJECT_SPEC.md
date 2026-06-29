FoodCourtCare API Specification
Tech Stack

Backend: Laravel 12

Database: MySQL

Authentication: Laravel Sanctum

Response Format: JSON

Roles:

Member
Vendor
Admin
Authentication

POST /api/auth/register

Request

{
"name": "string",
"email": "string",
"password": "string"
}

Response

{
"success": true,
"token": "string"
}

POST /api/auth/login

Request

{
"email": "string",
"password": "string"
}

Response

{
"success": true,
"token": "string"
}

GET /api/auth/me

Authentication Required

Response

{
"id": 1,
"name": "John"
}

Health Profile

GET /api/health-profile

POST /api/health-profile

PUT /api/health-profile

Fields

age
weight
height
bmi
Vendors

GET /api/vendors

GET /api/vendors/{id}

GET /api/vendors/popular

GET /api/vendors/search

Menus

GET /api/menus

GET /api/menus/{id}

GET /api/menus/search

GET /api/menus/category/{id}

GET /api/menus/taste/{id}

GET /api/menus/budget

GET /api/menus/cook-time

GET /api/menus/{id}/nutrition

Orders

POST /api/orders

GET /api/orders

GET /api/orders/{id}

PUT /api/orders/{id}/cancel

GET /api/orders/history

Queue

GET /api/queues/{orderId}

GET /api/queues/{id}/status

GET /api/queues/{id}/logs

GET /api/queues/{id}/estimate

Payments

POST /api/payments

GET /api/payments/{id}

GET /api/payments/history

Favorites

POST /api/favorites

GET /api/favorites

DELETE /api/favorites/{id}

Reviews

POST /api/reviews

GET /api/vendors/{id}/reviews

PUT /api/reviews/{id}

DELETE /api/reviews/{id}

Notifications

GET /api/notifications

PUT /api/notifications/{id}/read

Vendor APIs

GET /api/vendor/menus

POST /api/vendor/menus

PUT /api/vendor/menus/{id}

DELETE /api/vendor/menus/{id}

GET /api/vendor/orders

PUT /api/vendor/orders/{id}/status

PUT /api/vendor/queues/{id}/status

Admin APIs

GET /api/admin/users

PUT /api/admin/users/{id}

DELETE /api/admin/users/{id}

GET /api/admin/vendors

PUT /api/admin/vendors/{id}

DELETE /api/admin/vendors/{id}

GET /api/admin/dashboard