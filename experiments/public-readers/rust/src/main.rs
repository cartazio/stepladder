// Author: Carter Schonwald
// Eager generic or semantic construction. No tessellation or parallel API.
use std::{env, error::Error, fs, hint::black_box, time::Instant};

fn main() -> Result<(), Box<dyn Error>> {
    let mut args = env::args().skip(1);
    let backend = args.next().ok_or("missing backend")?;
    let path = args.next().ok_or("missing input")?;
    if args.next().is_some() {
        return Err("unexpected argument".into());
    }
    let begin = Instant::now();
    let bytes = fs::read(&path)?;
    let read_seconds = begin.elapsed().as_secs_f64();
    let input_bytes = bytes.len();
    match backend.as_str() {
        "step-p21" => {
            let text = std::str::from_utf8(&bytes)?;
            let (rest, model) = step_p21::parser::exchange::exchange_file(text)
                .map_err(|_| "step-p21 rejected input")?;
            if !rest.trim().is_empty() {
                return Err("step-p21 left unconsumed input".into());
            }
            black_box(&model);
            let seconds = begin.elapsed().as_secs_f64();
            let entities: usize = model
                .data
                .iter()
                .map(|section| section.entities.len())
                .sum();
            report(&backend, input_bytes, read_seconds, seconds, entities);
            black_box(model);
        }
        "openbim-step" => {
            let model = openbim_step::parse(&bytes).map_err(|_| "openbim-step rejected input")?;
            black_box(&model);
            let seconds = begin.elapsed().as_secs_f64();
            report(
                &backend,
                input_bytes,
                read_seconds,
                seconds,
                model.data.records.len(),
            );
            black_box(model);
        }
        "stepperoni" => {
            let model = stepperoni::parse(&bytes)?;
            black_box(&model);
            let seconds = begin.elapsed().as_secs_f64();
            report(
                &backend,
                input_bytes,
                read_seconds,
                seconds,
                model.entities.len(),
            );
            black_box(model);
        }
        "step-io" => {
            let (model, accounting) = step_io::read(bytes.as_slice())?;
            black_box(&model);
            let seconds = begin.elapsed().as_secs_f64();
            report(
                &backend,
                input_bytes,
                read_seconds,
                seconds,
                accounting.entities_kept,
            );
            println!(
                "read={} kept={} added={} dropped={} normalized={} parse_warnings={}",
                accounting.entities_read,
                accounting.entities_kept,
                accounting.entities_added,
                accounting.dropped.len(),
                accounting.normalized.len(),
                accounting.parse_warnings.len()
            );
            let mut reasons = std::collections::BTreeMap::new();
            for (_, reason) in &accounting.normalized {
                *reasons.entry(*reason).or_insert(0usize) += 1;
            }
            for (reason, count) in reasons {
                println!("normalized_count={count} reason={reason:?}");
            }
            black_box(model);
        }
        "foxtrot" => {
            let flattened = foxtrot_step::step_file::StepFile::strip_flatten(&bytes);
            let model = foxtrot_step::step_file::StepFile::parse(&flattened);
            black_box(&model);
            let seconds = begin.elapsed().as_secs_f64();
            let entities = model
                .0
                .iter()
                .filter(|entity| !matches!(entity, foxtrot_step::ap214::Entity::_EmptySlot))
                .count();
            report(&backend, input_bytes, read_seconds, seconds, entities);
            let failed = model
                .0
                .iter()
                .filter(|entity| matches!(entity, foxtrot_step::ap214::Entity::_FailedToParse))
                .count();
            println!("failed_entities={failed}");
            black_box(model);
        }
        _ => return Err("unknown backend".into()),
    }
    Ok(())
}

fn report(backend: &str, bytes: usize, read: f64, seconds: f64, entities: usize) {
    println!(
        "{{\"backend\":\"{backend}\",\"input_bytes\":{bytes},\"read_seconds\":{read:.9},\"load_seconds\":{seconds:.9},\"entities\":{entities}}}"
    );
}
