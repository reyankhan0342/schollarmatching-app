/// API-backed form descriptions matched to Laravel controller validation.
class FieldSpec {
  const FieldSpec(this.key, this.label, {this.required = false,
    this.kind = 'text', this.choices = const []});
  final String key, label, kind;
  final bool required;
  final List<String> choices;
}

class ProfileSchema {
  const ProfileSchema(this.slug, this.title, this.fields, this.displayKey);
  final String slug, title, displayKey;
  final List<FieldSpec> fields;
}

abstract final class ProfileSchemas {
  static const education = ProfileSchema('educations', 'Education', [
    FieldSpec('qualification_level', 'Qualification (BS, MS, PhD)', required: true),
    FieldSpec('institution_name', 'Institution', required: true),
    FieldSpec('degree_title', 'Degree title'),
    FieldSpec('field_of_study', 'Field of study'),
    FieldSpec('country', 'Country'),
    FieldSpec('start_year', 'Start year', kind: 'integer'),
    FieldSpec('completion_year', 'Completion year', kind: 'integer'),
    FieldSpec('is_current', 'Currently studying', kind: 'bool'),
    FieldSpec('grading_system', 'Grading system', kind: 'choice', choices: ['CGPA', 'Percentage', 'Marks']),
    FieldSpec('cgpa', 'CGPA', kind: 'number'),
    FieldSpec('cgpa_scale', 'CGPA scale', kind: 'number'),
    FieldSpec('percentage', 'Percentage', kind: 'number'),
    FieldSpec('obtained_marks', 'Obtained marks', kind: 'integer'),
    FieldSpec('total_marks', 'Total marks', kind: 'integer'),
    FieldSpec('description', 'Notes', kind: 'multiline'),
  ], 'institution_name');

  static const experience = ProfileSchema('work-experiences', 'Experience', [
    FieldSpec('job_title', 'Job title', required: true),
    FieldSpec('company_name', 'Company', required: true),
    FieldSpec('employment_type', 'Employment type'),
    FieldSpec('location', 'Location'),
    FieldSpec('description', 'Description', kind: 'multiline'),
    FieldSpec('start_date', 'Start date (YYYY-MM-DD)', required: true, kind: 'date'),
    FieldSpec('end_date', 'End date (YYYY-MM-DD)', kind: 'date'),
    FieldSpec('is_current', 'Currently working here', kind: 'bool'),
  ], 'job_title');

  static const proposals = ProfileSchema('research-proposals', 'Research proposals', [
    FieldSpec('title', 'Proposal title', required: true),
    FieldSpec('research_field', 'Research field'),
    FieldSpec('abstract', 'Abstract', kind: 'multiline'),
    FieldSpec('research_objectives', 'Objectives', kind: 'multiline'),
    FieldSpec('research_methodology', 'Methodology', kind: 'multiline'),
    FieldSpec('expected_outcomes', 'Expected outcomes', kind: 'multiline'),
    FieldSpec('keywords', 'Keywords (comma separated)', kind: 'list'),
    FieldSpec('target_degree', 'Target degree'),
    FieldSpec('status', 'Status', kind: 'choice', choices: ['draft', 'ready', 'archived']),
  ], 'title');

  static const projects = ProfileSchema('projects', 'Projects', [
    FieldSpec('title', 'Project title', required: true),
    FieldSpec('project_type', 'Project type'),
    FieldSpec('role', 'Your role'),
    FieldSpec('description', 'Description', kind: 'multiline'),
    FieldSpec('research_field', 'Research field'),
    FieldSpec('technologies', 'Technologies (comma separated)', kind: 'list'),
    FieldSpec('project_url', 'Project URL', kind: 'url'),
    FieldSpec('repository_url', 'Repository URL', kind: 'url'),
    FieldSpec('start_date', 'Start date (YYYY-MM-DD)', kind: 'date'),
    FieldSpec('end_date', 'End date (YYYY-MM-DD)', kind: 'date'),
    FieldSpec('is_ongoing', 'Ongoing project', kind: 'bool'),
  ], 'title');

  static const certifications = ProfileSchema('certifications', 'Certifications', [
    FieldSpec('title', 'Certificate title', required: true),
    FieldSpec('issuing_organization', 'Issuing organization', required: true),
    FieldSpec('issue_date', 'Issue date (YYYY-MM-DD)', kind: 'date'),
    FieldSpec('expiry_date', 'Expiry date (YYYY-MM-DD)', kind: 'date'),
    FieldSpec('does_not_expire', 'Does not expire', kind: 'bool'),
    FieldSpec('credential_id', 'Credential ID'),
    FieldSpec('credential_url', 'Credential URL', kind: 'url'),
    FieldSpec('description', 'Description', kind: 'multiline'),
  ], 'title');

  static const publications = ProfileSchema('publications', 'Publications', [
    FieldSpec('title', 'Publication title', required: true),
    FieldSpec('publication_type', 'Publication type'),
    FieldSpec('journal_or_conference', 'Journal or conference'),
    FieldSpec('publisher', 'Publisher'),
    FieldSpec('authors', 'Authors (comma separated)', kind: 'list'),
    FieldSpec('abstract', 'Abstract', kind: 'multiline'),
    FieldSpec('keywords', 'Keywords (comma separated)', kind: 'list'),
    FieldSpec('research_field', 'Research field'),
    FieldSpec('doi', 'DOI'),
    FieldSpec('publication_url', 'Publication URL', kind: 'url'),
    FieldSpec('publication_date', 'Publication date (YYYY-MM-DD)', kind: 'date'),
    FieldSpec('status', 'Status', kind: 'choice', choices: [
      'draft', 'submitted', 'under_review', 'accepted', 'published', 'rejected'
    ]),
  ], 'title');

  static const all = [education, experience, proposals, projects, certifications, publications];
}
