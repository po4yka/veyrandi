# Design

The owner decided that a rule on an archived account stays editable. The form keeps the identity of the account that it loaded, and the list of the picker is the active accounts and that account. The currency of the amount comes from the same list, so the amount is read in the currency of the archived account.

An archived account is not offered for a new rule: the list has an archived account only when the form loaded a rule that uses it. The person can move the rule to an active account in the same form.

Alternative: refuse the archive of an account that a rule uses. That blocks a common action for a case that the data model accepts, so it was not selected.
