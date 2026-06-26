export class VantageError extends Error {
  constructor(code, message, { status = 500, details } = {}) {
    super(message);
    this.name = this.constructor.name;
    this.code = code;
    this.status = status;
    this.details = details;
  }
}

export class BadRequestError extends VantageError {
  constructor(message, details) {
    super('INVALID_REQUEST', message, { status: 400, details });
  }
}

export class SeedDataError extends VantageError {
  constructor(message, details) {
    super('SEED_DATA_ERROR', message, { status: 500, details });
  }
}

export class SpecValidationError extends VantageError {
  constructor(message, details) {
    super('SPEC_VALIDATION_ERROR', message, { status: 500, details });
  }
}
