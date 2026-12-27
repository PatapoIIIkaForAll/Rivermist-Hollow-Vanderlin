#ifdef UNIT_TESTS

#define CHECK_THAT(condition, message) note(!!(condition), message, __FILE__, __LINE__)
#define CHECK_NEEDED(condition, message) if(!note(!!(condition), message, __FILE__, __LINE__)) { return }
#define CHECK_SAME(actual, expected, what) compare(actual, expected, what, __FILE__, __LINE__)

#define CHECK_ON_PAPER 1
#define CHECK_ON_POLYGON 2
#define CHECK_ON_PREMISES 4

#define CHECK_PASSED "passed"
#define CHECK_FAILED "failed"
#define CHECK_SKIPPED "skipped"

#define CHECK_MAP "Minimum"
#ifdef ENTERPRISE_CHECK_ONLY
#define CHECK_ON_ANY_MAP TRUE
#define CHECK_SLOW_TOO TRUE
#else
#define CHECK_ON_ANY_MAP FALSE
#define CHECK_SLOW_TOO FALSE
#endif

#define CHECK_FAILURES_MAX 12
#define CHECK_NAME_DAYS 100
#define CHECK_NAME_STRANGERS 500
#define CHECK_PACE (0.1 SECONDS)
#define CHECK_PURSE 5000
#define CHECK_SHEET_PICTURES 5
#define CHECK_TREASURY 100000
#define CHECK_REPORT_PATH "data/enterprise_check.json"
#define CHECK_TRAIT_SOURCE "enterprise_check"

#include "check.dm"
#include "check_annex.dm"
#include "check_blueprint.dm"
#include "check_books.dm"
#include "check_business.dm"
#include "check_chaos.dm"
#include "check_courting.dm"
#include "check_crowd.dm"
#include "check_dealings.dm"
#include "check_fright.dm"
#include "check_goods.dm"
#include "check_guests.dm"
#include "check_hands.dm"
#include "check_host.dm"
#include "check_house.dm"
#include "check_integrity.dm"
#include "check_keys.dm"
#include "check_lodging.dm"
#include "check_money.dm"
#include "check_orders.dm"
#include "check_owner.dm"
#include "check_prices.dm"
#include "check_regulars.dm"
#include "check_run.dm"
#include "check_sale.dm"
#include "check_shifts.dm"
#include "check_stage.dm"
#include "check_tables.dm"
#include "check_trouble.dm"
#include "check_unlocks.dm"
#include "check_vessels.dm"
#include "check_windows.dm"
#include "check_workshop.dm"

#undef CHECK_THAT
#undef CHECK_NEEDED
#undef CHECK_SAME
#undef CHECK_ON_PAPER
#undef CHECK_ON_POLYGON
#undef CHECK_ON_PREMISES
#undef CHECK_PASSED
#undef CHECK_FAILED
#undef CHECK_SKIPPED
#undef CHECK_MAP
#undef CHECK_ON_ANY_MAP
#undef CHECK_SLOW_TOO
#undef CHECK_FAILURES_MAX
#undef CHECK_PACE
#undef CHECK_PURSE
#undef CHECK_SHEET_PICTURES
#undef CHECK_TREASURY
#undef CHECK_REPORT_PATH
#undef CHECK_TRAIT_SOURCE

#endif
